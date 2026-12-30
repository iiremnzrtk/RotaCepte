"""AI destekli seyahat rotası üretimi ve çevrimdışı paket servisleri."""

import json
from collections import defaultdict
from datetime import UTC, datetime
from statistics import median
from typing import Any

from fastapi import HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session, joinedload

from app.models import Kullanici, Mekan, SeyahatRotasi
from app.schemas.rota import (
    AiProgramSemasi,
    CevrimdisiMekanOzeti,
    CevrimdisiRotaPaketi,
    RotaUretimIstegi,
    RotaYaniti,
)
from app.services import gemini
from app.services.gemini import Ileti
from app.services.konum import mesafe_m
from app.services.mekan import sadelestir

# Gemini'ye verilen listede kategorilerin payı; dolmayan pay diğerlerine kalır.
_PAYLAR = {"gezi_kultur": 0.5, "gastronomi": 0.4, "kisisel_bakim": 0.1}


def _il(mekan: Mekan) -> str:
    """Adresin son parçası: "Konak, İzmir" -> "izmir", "Bartın Merkez" -> "bartin"."""
    return sadelestir((mekan.adres or "").rsplit(",", 1)[-1]).removesuffix(" merkez").strip()


def _sehir_mekanlari(mekanlar: list[Mekan], sehir: str | None) -> list[Mekan]:
    """Tek ilin mekânları; il verilmezse en çok mekânı olan."""
    iller: dict[str, list[Mekan]] = defaultdict(list)
    for m in mekanlar:
        if il := _il(m):
            iller[il].append(m)
    if sehir is None:
        return max(iller.values(), key=len, default=[])
    secilen = iller.get(sadelestir(sehir).strip(), [])
    if not secilen:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Bu şehirde kayıtlı mekân yok.")
    return secilen


def _rota_adaylari(mekanlar: list[Mekan], butce: str, limit: int) -> list[Mekan]:
    """Bütçeye uyan, kategorilere dağılmış, puanı yüksek ve merkeze yakın mekânlar."""
    mekanlar = [m for m in mekanlar if m.fiyat_segmenti <= butce] or mekanlar
    if not mekanlar:
        return []
    # Ortanca, ilin uzak ilçelerinden etkilenmez; mekânların yoğun olduğu yeri verir.
    merkez = median(m.enlem for m in mekanlar), median(m.boylam for m in mekanlar)
    sirali = sorted(
        mekanlar, key=lambda m: (-(m.ortalama_puan or 0), mesafe_m(*merkez, m.enlem, m.boylam))
    )
    secilen: list[Mekan] = []
    for modul, pay in _PAYLAR.items():
        uygun = [m for m in sirali if m.kategori and m.kategori.modul_turu == modul]
        secilen += uygun[: round(limit * pay)]
    alinan = {m.mekan_id for m in secilen}
    kalan = [m for m in sirali if m.mekan_id not in alinan]
    return secilen + kalan[: limit - len(secilen)]


def rota_olustur(db: Session, kullanici: Kullanici, istek: RotaUretimIstegi) -> SeyahatRotasi:
    """Gemini üzerinden yapılandırılmış JSON rota üretip `seyahat_rotalari` tablosuna kaydeder."""
    dil = istek.dil or kullanici.tercih_dili or "tr"
    sorgu = select(Mekan).options(joinedload(Mekan.kategori)).order_by(Mekan.mekan_id)
    adaylar = _rota_adaylari(
        _sehir_mekanlari(list(db.scalars(sorgu).all()), istek.sehir),
        istek.butce,
        limit=min(90, max(30, istek.gun_sayisi * 12)),
    )

    mekan_listesi = [
        {
            "mekan_id": m.mekan_id,
            "mekan_adi": m.mekan_adi,
            "adres": m.adres or "",
            "fiyat_segmenti": m.fiyat_segmenti,
            "aciklama": m.aciklama or "",
        }
        for m in adaylar
    ]
    db.commit()  # Gemini beklenirken veritabanı bağlantısı havuza dönsün.

    talimat = (
        "Sen RotaCepte için saatlik gezi rotası üreten bir seyahat planlayıcısısın. "
        "Yalnızca verilen şemaya uygun JSON döndür."
    )
    istem = (
        f"Dil: {dil}. {istek.gun_sayisi} günlük, bütçe seviyesi {istek.butce} (1=ekonomik, 2=orta, "
        f"3=yüksek), ilgi alanları: {', '.join(istek.ilgi_alanlari) or 'genel gezi'} olan bir "
        f"seyahat programı oluştur. Her gün {istek.baslangic_saati} saatinde başlasın. "
        "Aynı güne birbirine yakın yerleri koy, bir mekânı tekrar etme. "
        f"Yalnızca şu mekânları kullan: {json.dumps(mekan_listesi, ensure_ascii=False)}"
    )
    program = gemini.json_uret(
        AiProgramSemasi,
        talimat=talimat,
        iletiler=[Ileti("kullanici", istem)],
        # Gün başına yaklaşık altı durak sığmalı; kısa sınır uzun rotayı yarıda keser.
        max_token=min(16_384, 1024 + istek.gun_sayisi * 900),
        zaman_asimi_sn=35,  # mobil uygulama 45 saniye bekler
        yedek_sn=12,
    )

    # Model listede olmayan bir numara uydurursa durak başka bir mekâna bağlanmasın.
    gecerli = {m["mekan_id"] for m in mekan_listesi}
    for gun in program.gunler:
        for durak in gun.duraklar:
            if durak.mekan_id not in gecerli:
                durak.mekan_id = None

    program_json: dict[str, Any] = program.model_dump()
    program_json["kaynak"] = "gemini"

    yeni_rota = SeyahatRotasi(
        kullanici_id=kullanici.kullanici_id,
        rota_basligi=program.rota_basligi[:150],
        gun_sayisi=istek.gun_sayisi,
        butce=istek.butce,
        ilgi_alanlari=istek.ilgi_alanlari,
        ai_program_json=program_json,
        cevrimdisi_paket=istek.cevrimdisi_paket,
    )
    db.add(yeni_rota)
    db.commit()
    db.refresh(yeni_rota)
    return yeni_rota


def kullanici_rotalarini_listele(db: Session, kullanici_id: int) -> list[SeyahatRotasi]:
    sorgu = (
        select(SeyahatRotasi)
        .where(SeyahatRotasi.kullanici_id == kullanici_id)
        .order_by(SeyahatRotasi.olusturma_tarihi.desc(), SeyahatRotasi.rota_id.desc())
    )
    return list(db.scalars(sorgu).all())


def rota_getir_yetkili(db: Session, rota_id: int, kullanici_id: int) -> SeyahatRotasi:
    """Rotayı yalnızca sahibi olan kullanıcıya döndürür."""
    rota = db.get(SeyahatRotasi, rota_id)
    if rota is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Rota bulunamadı.")
    if rota.kullanici_id != kullanici_id:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Bu rotaya erişim yetkin yok.")
    return rota


def cevrimdisi_paket_hazirla(db: Session, rota: SeyahatRotasi) -> CevrimdisiRotaPaketi:
    """Rota içindeki mekânları toplayarak çevrimdışı indirilebilir paket oluşturur."""
    mekan_idleri: set[int] = set()
    for gun in rota.ai_program_json.get("gunler", []):
        for durak in gun.get("duraklar", []):
            mekan_id = durak.get("mekan_id")
            if isinstance(mekan_id, int):
                mekan_idleri.add(mekan_id)

    mekanlar = (
        list(db.scalars(select(Mekan).where(Mekan.mekan_id.in_(mekan_idleri))).all())
        if mekan_idleri
        else []
    )
    mekan_ozetleri = [
        CevrimdisiMekanOzeti(
            mekan_id=m.mekan_id,
            mekan_adi=m.mekan_adi,
            adres=m.adres,
            enlem=m.enlem,
            boylam=m.boylam,
            fiyat_segmenti=m.fiyat_segmenti,
            sesli_rehber_url=m.sesli_rehber_url,
        )
        for m in mekanlar
    ]
    return CevrimdisiRotaPaketi(
        indirme_tarihi=datetime.now(UTC),
        rota=RotaYaniti.model_validate(rota),
        mekanlar=mekan_ozetleri,
    )
