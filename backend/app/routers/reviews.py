from fastapi import APIRouter, File, HTTPException, Query, UploadFile, status
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError

from app.models import Mekan, YorumPuan, YorumRaporu
from app.schemas.sosyal_admin import (
    RaporOlusturma,
    RaporYaniti,
    SayfaliYorumYaniti,
    YorumGuncelleme,
    YorumOlusturma,
    YorumYaniti,
)
from app.services.depolama import yorum_fotografi_yukle
from app.services.kullanici import puanlari_yenile
from app.yetki import Db, GirisYapan, KayitId

router = APIRouter(tags=["yorumlar"])


def _yorum_getir(db: Db, yorum_id: int) -> YorumPuan:
    yorum = db.get(YorumPuan, yorum_id)
    if yorum is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Yorum bulunamadı.")
    return yorum


@router.get("/places/{mekan_id}/reviews", response_model=SayfaliYorumYaniti)
def mekan_yorumlari(
    mekan_id: KayitId,
    db: Db,
    sayfa: int = Query(default=1, ge=1),
    sayfa_boyutu: int = Query(default=20, ge=1, le=100),
):
    """Mekânın yalnızca yayındaki yorumlarını sayfalı olarak listeler."""
    if db.get(Mekan, mekan_id) is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")

    filtre = (YorumPuan.mekan_id == mekan_id, YorumPuan.durum == "yayinda")
    toplam = db.scalar(select(func.count()).select_from(YorumPuan).where(*filtre)) or 0
    sorgu = (
        select(YorumPuan)
        .where(*filtre)
        .order_by(YorumPuan.tarih.desc(), YorumPuan.yorum_id.desc())
        .offset((sayfa - 1) * sayfa_boyutu)
        .limit(sayfa_boyutu)
    )
    ogeler = list(db.scalars(sorgu).all())
    return SayfaliYorumYaniti(toplam=toplam, sayfa=sayfa, sayfa_boyutu=sayfa_boyutu, ogeler=ogeler)


@router.post(
    "/places/{mekan_id}/reviews", response_model=YorumYaniti, status_code=status.HTTP_201_CREATED
)
def yorum_ekle(mekan_id: KayitId, istek: YorumOlusturma, kullanici: GirisYapan, db: Db):
    """Mekâna 1-5 puan ve yorum ekler; mekânın ortalama puanını günceller."""
    if db.get(Mekan, mekan_id) is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")

    yorum = YorumPuan(
        mekan_id=mekan_id,
        kullanici_id=kullanici.kullanici_id,
        puan=istek.puan,
        yorum_metni=istek.yorum_metni,
    )
    db.add(yorum)
    try:
        db.flush()
    except IntegrityError as hata:
        db.rollback()
        raise HTTPException(
            status.HTTP_409_CONFLICT, "Bu mekân için zaten bir yorumun var."
        ) from hata

    puanlari_yenile(db, [mekan_id])
    db.commit()
    db.refresh(yorum)
    return yorum


@router.patch("/reviews/{yorum_id}", response_model=YorumYaniti)
def yorum_guncelle(yorum_id: KayitId, istek: YorumGuncelleme, kullanici: GirisYapan, db: Db):
    """Yalnızca yorum sahibi kendi yorumunu ve puanını güncelleyebilir."""
    yorum = _yorum_getir(db, yorum_id)
    if yorum.kullanici_id != kullanici.kullanici_id:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Yalnızca kendi yorumunu güncelleyebilirsin.")

    if istek.puan is not None:
        yorum.puan = istek.puan
    if istek.yorum_metni is not None:
        yorum.yorum_metni = istek.yorum_metni

    puanlari_yenile(db, [yorum.mekan_id])
    db.commit()
    db.refresh(yorum)
    return yorum


@router.delete("/reviews/{yorum_id}", status_code=status.HTTP_204_NO_CONTENT)
def yorum_sil(yorum_id: KayitId, kullanici: GirisYapan, db: Db) -> None:
    """Yorum sahibi veya admin yorumu silebilir; ardından mekân puanları yenilenir."""
    yorum = _yorum_getir(db, yorum_id)
    if yorum.kullanici_id != kullanici.kullanici_id and kullanici.rol != "admin":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Bu yorumu silme yetkin yok.")

    mekan_id = yorum.mekan_id
    db.delete(yorum)
    db.flush()
    puanlari_yenile(db, [mekan_id])
    db.commit()


@router.post("/reviews/{yorum_id}/photo", response_model=YorumYaniti)
async def yorum_fotografi_ekle(
    yorum_id: KayitId,
    kullanici: GirisYapan,
    db: Db,
    photo: UploadFile = File(...),
):
    """Yalnızca yorum sahibi en fazla 5 MB boyutunda JPG/PNG fotoğraf yükleyebilir."""
    yorum = _yorum_getir(db, yorum_id)
    if yorum.kullanici_id != kullanici.kullanici_id:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Bu yoruma fotoğraf ekleme yetkin yok.")

    veri = await photo.read()
    yorum.foto_url = yorum_fotografi_yukle(kullanici.kullanici_id, yorum_id, veri, photo.content_type)
    db.commit()
    db.refresh(yorum)
    return yorum


@router.post(
    "/reviews/{yorum_id}/report", response_model=RaporYaniti, status_code=status.HTTP_201_CREATED
)
def yorum_raporla(yorum_id: KayitId, istek: RaporOlusturma, kullanici: GirisYapan, db: Db):
    """Giriş yapmış herhangi bir kullanıcı uygunsuz yorumu raporlayabilir."""
    _yorum_getir(db, yorum_id)
    rapor = YorumRaporu(
        yorum_id=yorum_id,
        raporlayan_id=kullanici.kullanici_id,
        sebep=istek.sebep,
    )
    db.add(rapor)
    try:
        db.commit()
    except IntegrityError as hata:
        db.rollback()
        raise HTTPException(status.HTTP_409_CONFLICT, "Bu yorumu zaten raporladın.") from hata
    db.refresh(rapor)
    return rapor
