"""AI destekli seyahat rotası üretimi ve çevrimdışı paket servisleri."""

import json
from datetime import UTC, datetime
from typing import Any

import httpx
from fastapi import HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import settings
from app.models import Kullanici, Mekan, SeyahatRotasi
from app.schemas.rota import (
    AiProgramSemasi,
    CevrimdisiMekanOzeti,
    CevrimdisiRotaPaketi,
    GunlukProgram,
    RotaUretimIstegi,
    RotaYaniti,
    SaatlikDurak,
)

_GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"


def _saat_ekle(baslangic: str, ek_dakika: int) -> str:
    saat, dakika = map(int, baslangic.split(":"))
    toplam = (saat * 60 + dakika + ek_dakika) % (24 * 60)
    return f"{toplam // 60:02d}:{toplam % 60:02d}"


def _gemini_program_uret(
    istek: RotaUretimIstegi, mekanlar: list[Mekan], dil: str
) -> AiProgramSemasi | None:
    api_key = settings.gemini_api_key.get_secret_value().strip()
    if not api_key:
        return None

    mekan_listesi = [
        {
            "mekan_id": m.mekan_id,
            "mekan_adi": m.mekan_adi,
            "fiyat_segmenti": m.fiyat_segmenti,
            "aciklama": m.aciklama or "",
        }
        for m in mekanlar[:30]
    ]
    istem = (
        f"Dil: {dil}. {istek.gun_sayisi} günlük, bütçe seviyesi {istek.butce} (1=ekonomik, 2=orta, "
        f"3=yüksek), ilgi alanları: {', '.join(istek.ilgi_alanlari) or 'genel gezi'} olan bir "
        f"seyahat programı oluştur. Her gün {istek.baslangic_saati} saatinde başlasın. "
        f"Mümkünse şu mekânları kullan: {json.dumps(mekan_listesi, ensure_ascii=False)}"
    )
    govde = {
        "contents": [{"parts": [{"text": istem}]}],
        "generationConfig": {
            "responseMimeType": "application/json",
            "responseSchema": AiProgramSemasi.model_json_schema(),
        },
    }
    try:
        yanit = httpx.post(
            _GEMINI_URL.format(model=settings.gemini_model),
            params={"key": api_key},
            json=govde,
            timeout=25.0,
        )
        yanit.raise_for_status()
        metin = yanit.json()["candidates"][0]["content"]["parts"][0]["text"]
        return AiProgramSemasi.model_validate_json(metin)
    except (httpx.HTTPError, KeyError, IndexError, ValueError):
        return None


def _yerel_program_uret(
    istek: RotaUretimIstegi, mekanlar: list[Mekan], dil: str
) -> AiProgramSemasi:
    ilgi_ozeti = ", ".join(istek.ilgi_alanlari) if istek.ilgi_alanlari else "Şehir Keşfi"
    uygun_mekanlar = [m for m in mekanlar if m.fiyat_segmenti <= istek.butce] or mekanlar

    gunler: list[GunlukProgram] = []
    for gun_no in range(1, istek.gun_sayisi + 1):
        duraklar: list[SaatlikDurak] = []
        gecerli_saat = istek.baslangic_saati
        for sira in range(3):
            if uygun_mekanlar:
                secilen = uygun_mekanlar[(gun_no - 1 + sira) % len(uygun_mekanlar)]
                mekan_id: int | None = secilen.mekan_id
                mekan_adi = secilen.mekan_adi
                aktivite = secilen.aciklama or f"{secilen.mekan_adi} ziyareti"
            else:
                mekan_id = None
                mekan_adi = f"Önerilen Durak {gun_no}.{sira + 1}"
                aktivite = f"{ilgi_ozeti} odaklı keşif"

            duraklar.append(
                SaatlikDurak(
                    saat=gecerli_saat,
                    mekan_id=mekan_id,
                    mekan_adi=mekan_adi,
                    aktivite=aktivite,
                    sure_dakika=90,
                    notlar=f"Bütçe seviyesi {istek.butce} için planlandı ({dil}).",
                )
            )
            gecerli_saat = _saat_ekle(gecerli_saat, 120)

        gunler.append(
            GunlukProgram(gun=gun_no, tema=f"{gun_no}. Gün: {ilgi_ozeti}", duraklar=duraklar)
        )

    return AiProgramSemasi(
        rota_basligi=f"{istek.gun_sayisi} Günlük {ilgi_ozeti} Rotası",
        ozet=f"Bütçe {istek.butce} ve seçilen ilgi alanlarına göre saatlik plan.",
        gunler=gunler,
    )


def rota_olustur(db: Session, kullanici: Kullanici, istek: RotaUretimIstegi) -> SeyahatRotasi:
    """AI veya yerel yedek planlayıcı ile rota üretip `seyahat_rotalari` tablosuna kaydeder."""
    dil = istek.dil or kullanici.tercih_dili or "tr"
    mekanlar = list(db.scalars(select(Mekan).order_by(Mekan.mekan_id)).all())

    program = _gemini_program_uret(istek, mekanlar, dil)
    kaynak = "gemini" if program is not None else "yerel_yedek"
    if program is None:
        program = _yerel_program_uret(istek, mekanlar, dil)

    program_json: dict[str, Any] = program.model_dump()
    program_json["kaynak"] = kaynak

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
