"""AI destekli seyahat rotası üretimi ve çevrimdışı paket servisleri."""

import json
from datetime import UTC, datetime
from typing import Any

from fastapi import HTTPException, status
from sqlalchemy import or_, select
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


def _aday_mekanlar(db: Session, il: str | None) -> list[Mekan]:
    """Gemini'ye gönderilecek en çok 30 mekân: gezi yerleri ve işletmeler dengeli."""
    sorgu = select(Mekan).options(joinedload(Mekan.kategori))
    if il:
        # Adres "..., Kocaeli" diye biter; eski kayıtlarda "Bartın Merkez" de var.
        sorgu = sorgu.where(
            or_(
                Mekan.adres.endswith(il, autoescape=True),
                Mekan.adres.startswith(il, autoescape=True),
            )
        )
    # Fotoğrafı girilmiş yerler elle hazırlandı, önce onlar gelir.
    sorgu = sorgu.order_by(
        Mekan.ortalama_puan.desc(), Mekan.kapak_foto_url.is_(None), Mekan.mekan_id
    )
    mekanlar = list(db.scalars(sorgu).all())
    gezi = [m for m in mekanlar if m.kategori.modul_turu == "gezi_kultur"][:18]
    diger = [m for m in mekanlar if m.kategori.modul_turu != "gezi_kultur"][: 30 - len(gezi)]
    return gezi + diger


def rota_olustur(db: Session, kullanici: Kullanici, istek: RotaUretimIstegi) -> SeyahatRotasi:
    """Gemini üzerinden yapılandırılmış JSON rota üretip `seyahat_rotalari` tablosuna kaydeder."""
    dil = istek.dil or kullanici.tercih_dili or "tr"
    mekanlar = _aday_mekanlar(db, istek.il)

    mekan_listesi = [
        {
            "mekan_id": m.mekan_id,
            "mekan_adi": m.mekan_adi,
            "fiyat_segmenti": m.fiyat_segmenti,
            "aciklama": m.aciklama or "",
            "adres": m.adres or "",
        }
        for m in mekanlar
    ]
    db.commit()  # Gemini beklenirken veritabanı bağlantısı havuza dönsün.

    talimat = (
        "Sen RotaCepte için saatlik gezi rotası üreten bir seyahat planlayıcısısın. "
        "Yalnızca verilen şemaya uygun JSON döndür."
    )
    istem = (
        f"Dil: {dil}. {istek.gun_sayisi} günlük, bütçe seviyesi {istek.butce} (1=ekonomik, 2=orta, "
        f"3=yüksek), ilgi alanları: {', '.join(istek.ilgi_alanlari) or 'genel gezi'} olan bir "
        f"seyahat programı oluştur. "
        + (f"Bütün duraklar {istek.il} ilinde olsun. " if istek.il else "Duraklar tek ilde olsun. ")
        + f"Her gün {istek.baslangic_saati} saatinde başlasın. "
        f"Mümkünse şu mekânları kullan: {json.dumps(mekan_listesi, ensure_ascii=False)}"
    )
    program = gemini.json_uret(
        AiProgramSemasi,
        talimat=talimat,
        iletiler=[Ileti("kullanici", istem)],
        max_token=2048,
        zaman_asimi_sn=15,
        yedek_sn=None,
    )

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
