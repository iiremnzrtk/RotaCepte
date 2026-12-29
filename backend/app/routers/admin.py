from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status

from app.models import Kullanici
from app.schemas.kullanici import KullaniciYaniti, RolGuncelleme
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
