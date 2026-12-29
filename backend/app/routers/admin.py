from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select, update

from app.models import Kategori, Kullanici, Mekan, UlasimHatti, YorumPuan, YorumRaporu
from app.schemas.kullanici import KullaniciYaniti, RolGuncelleme
from app.schemas.sosyal_admin import (
    AdminYorumDurumIstegi,
    MekanGuncelleme,
    MekanOlusturma,
    MekanYaniti,
    RaporYaniti,
    UlasimGuncelleme,
    UlasimOlusturma,
    UlasimYaniti,
    YorumYaniti,
)
from app.services.kullanici import puanlari_yenile
from app.yetki import Db, KayitId, rol_gerekli

router = APIRouter(prefix="/admin", tags=["admin"])

Admin = Annotated[Kullanici, Depends(rol_gerekli("admin"))]


@router.patch("/users/{kullanici_id}/role", response_model=KullaniciYaniti)
def rol_degistir(kullanici_id: KayitId, istek: RolGuncelleme, admin: Admin, db: Db) -> Kullanici:
    # Sistem yanlışlıkla adminsiz kalmasın.
    if kullanici_id == admin.kullanici_id:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Kendi rolünü değiştiremezsin.")
    hedef = db.get(Kullanici, kullanici_id)
    if hedef is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Kullanıcı bulunamadı.")
    hedef.rol = istek.rol
    db.commit()
    return hedef


@router.post("/places", response_model=MekanYaniti, status_code=status.HTTP_201_CREATED)
def admin_mekan_ekle(istek: MekanOlusturma, admin: Admin, db: Db):
    _ = admin
    if db.get(Kategori, istek.kategori_id) is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Kategori bulunamadı.")
    mekan = Mekan(**istek.model_dump())
    db.add(mekan)
    db.commit()
    db.refresh(mekan)
    return mekan


@router.patch("/places/{mekan_id}", response_model=MekanYaniti)
def admin_mekan_guncelle(mekan_id: KayitId, istek: MekanGuncelleme, admin: Admin, db: Db):
    _ = admin
    mekan = db.get(Mekan, mekan_id)
    if mekan is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")
    degisiklikler = istek.model_dump(exclude_unset=True)
    if "kategori_id" in degisiklikler and db.get(Kategori, degisiklikler["kategori_id"]) is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Kategori bulunamadı.")
    for alan, deger in degisiklikler.items():
        setattr(mekan, alan, deger)
    db.commit()
    db.refresh(mekan)
    return mekan


@router.delete("/places/{mekan_id}", status_code=status.HTTP_204_NO_CONTENT)
def admin_mekan_sil(mekan_id: KayitId, admin: Admin, db: Db) -> None:
    _ = admin
    mekan = db.get(Mekan, mekan_id)
    if mekan is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")
    db.delete(mekan)
    db.commit()


@router.post("/transit", response_model=UlasimYaniti, status_code=status.HTTP_201_CREATED)
def admin_ulasim_ekle(istek: UlasimOlusturma, admin: Admin, db: Db):
    _ = admin
    if db.get(Mekan, istek.mekan_id) is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")
    hat = UlasimHatti(**istek.model_dump())
    db.add(hat)
    db.commit()
    db.refresh(hat)
    return hat


@router.patch("/transit/{hat_id}", response_model=UlasimYaniti)
def admin_ulasim_guncelle(hat_id: KayitId, istek: UlasimGuncelleme, admin: Admin, db: Db):
    _ = admin
    hat = db.get(UlasimHatti, hat_id)
    if hat is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Ulaşım hattı bulunamadı.")
    for alan, deger in istek.model_dump(exclude_unset=True).items():
        setattr(hat, alan, deger)
    db.commit()
    db.refresh(hat)
    return hat


@router.delete("/transit/{hat_id}", status_code=status.HTTP_204_NO_CONTENT)
def admin_ulasim_sil(hat_id: KayitId, admin: Admin, db: Db) -> None:
    _ = admin
    hat = db.get(UlasimHatti, hat_id)
    if hat is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Ulaşım hattı bulunamadı.")
    db.delete(hat)
    db.commit()


@router.get("/reports", response_model=list[RaporYaniti])
def admin_raporlar(admin: Admin, db: Db):
    _ = admin
    sorgu = select(YorumRaporu).order_by(YorumRaporu.tarih.desc(), YorumRaporu.rapor_id.desc())
    return list(db.scalars(sorgu).all())


@router.patch("/reviews/{yorum_id}", response_model=YorumYaniti)
def admin_yorum_durumu(
    yorum_id: KayitId, istek: AdminYorumDurumIstegi, admin: Admin, db: Db
):
    """Yorumu gizler veya yayınlar; mekân puanını yeniden hesaplar ve raporları incelendi işaretler."""
    _ = admin
    yorum = db.get(YorumPuan, yorum_id)
    if yorum is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Yorum bulunamadı.")

    yorum.durum = istek.durum
    db.execute(
        update(YorumRaporu)
        .where(YorumRaporu.yorum_id == yorum_id, YorumRaporu.durum == "beklemede")
        .values(durum="incelendi")
    )
    puanlari_yenile(db, [yorum.mekan_id])
    db.commit()
    db.refresh(yorum)
    return yorum
