"""AI destekli seyahat rotası üretimi ve çevrimdışı paket servisleri."""

import json
from collections import Counter
from datetime import UTC, date, datetime, time, timedelta
from statistics import median
from typing import Any

from fastapi import HTTPException, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session, joinedload, selectinload

from app.models import Kullanici, Mekan, SeyahatRotasi
from app.schemas.rota import (
    AiProgramSemasi,
    CevrimdisiMekanOzeti,
    CevrimdisiRotaPaketi,
    RotaUretimIstegi,
    RotaYaniti,
)
from app.services import gemini
from app.services.asistan import acik_mi
from app.services.gemini import Ileti
from app.services.konum import mesafe_m


def _aday_mekanlar(
    db: Session, il: str | None, butce: str = "3", limit: int = 30
) -> list[Mekan]:
    """Gemini'ye gönderilecek mekânlar: bütçeye uyan, gezi yerleri ve işletmeler dengeli."""
    sorgu = select(Mekan).options(
        joinedload(Mekan.kategori), selectinload(Mekan.calisma_saatleri)
    )
    if il:
        # Adres "..., Kocaeli" diye biter; eski kayıtlarda "Bartın Merkez" de var.
        sorgu = sorgu.where(
            or_(
                Mekan.adres.endswith(il, autoescape=True),
                Mekan.adres.startswith(il, autoescape=True),
            )
        )
    mekanlar = list(db.scalars(sorgu).all())
    mekanlar = [m for m in mekanlar if m.fiyat_segmenti <= butce] or mekanlar
    if not mekanlar:
        return []
    # Fotoğrafı girilmiş yerler elle hazırlandı, önce onlar gelir. Eşitlikte ilin merkezine
    # yakın olan: ortanca, mekânların yoğun olduğu yeri verir, uzak ilçelerden etkilenmez.
    merkez = median(m.enlem for m in mekanlar), median(m.boylam for m in mekanlar)
    mekanlar.sort(
        key=lambda m: (
            -(m.ortalama_puan or 0),
            m.kapak_foto_url is None,
            mesafe_m(*merkez, m.enlem, m.boylam),
            m.mekan_id,
        )
    )
    gezi = [m for m in mekanlar if m.kategori.modul_turu == "gezi_kultur"][: limit * 3 // 5]
    diger = [m for m in mekanlar if m.kategori.modul_turu != "gezi_kultur"][: limit - len(gezi)]
    return gezi + diger


def _gezi_saatleri(mekan: Mekan, baslangic: date | None, gun_sayisi: int) -> dict[str, Any]:
    """Mekânın saatini haftanın günleri yerine rotanın gün numaralarıyla verir."""
    if baslangic is None or not mekan.calisma_saatleri:
        return {}
    haftalik = {
        s.gun: "kapalı" if s.kapali_mi else f"{s.acilis:%H:%M}-{s.kapanis:%H:%M}"
        for s in mekan.calisma_saatleri
    }
    gunler = {
        n: haftalik.get((baslangic + timedelta(days=n - 1)).isoweekday(), "kapalı")
        for n in range(1, gun_sayisi + 1)
    }
    olagan = Counter(gunler.values()).most_common(1)[0][0]
    farkli = {str(n): s for n, s in gunler.items() if s != olagan}
    return {"saatler": olagan} | ({"farkli_gunler": farkli} if farkli else {})


def _kapali_duraklari_cikar(
    program: AiProgramSemasi, mekanlar: list[Mekan], baslangic: date
) -> None:
    """Model saatlere uymazsa varışta kapalı olan durağı atar; günü boş bırakmaz."""
    saatler = {m.mekan_id: m.calisma_saatleri for m in mekanlar}
    for gun in program.gunler:
        tarih = baslangic + timedelta(days=gun.gun - 1)
        acik = []
        for durak in gun.duraklar:
            try:
                varis = datetime.combine(tarih, time.fromisoformat(durak.saat))
            except ValueError:  # şema 25:00 gibi bir saati geçirir
                acik.append(durak)
                continue
            if acik_mi(saatler.get(durak.mekan_id, []), varis) is not False:
                acik.append(durak)
        gun.duraklar = acik or gun.duraklar


def rota_olustur(db: Session, kullanici: Kullanici, istek: RotaUretimIstegi) -> SeyahatRotasi:
    """Gemini üzerinden yapılandırılmış JSON rota üretip `seyahat_rotalari` tablosuna kaydeder."""
    dil = istek.dil or kullanici.tercih_dili or "tr"
    # Uzun rotada mekân tekrarlanmasın diye liste günle büyür.
    limit = min(90, max(30, istek.gun_sayisi * 12))
    mekanlar = _aday_mekanlar(db, istek.il, istek.butce, limit)
    if istek.il and not mekanlar:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Bu şehirde kayıtlı mekân yok.")

    mekan_listesi = [
        {
            "mekan_id": m.mekan_id,
            "mekan_adi": m.mekan_adi,
            "fiyat_segmenti": m.fiyat_segmenti,
            "aciklama": m.aciklama or "",
            "adres": m.adres or "",
        }
        | _gezi_saatleri(m, istek.baslangic_tarihi, istek.gun_sayisi)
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
        "Mekânda saatler varsa durağın tamamı o saatlere sığsın; farkli_gunler o gün numarasında "
        "geçerlidir, kapalı gün o mekânı koyma. "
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
    if istek.baslangic_tarihi:
        _kapali_duraklari_cikar(program, mekanlar, istek.baslangic_tarihi)

    program_json: dict[str, Any] = program.model_dump()
    program_json["kaynak"] = "gemini"
    if istek.baslangic_tarihi:
        program_json["baslangic_tarihi"] = istek.baslangic_tarihi.isoformat()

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
