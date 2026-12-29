"""Rol tabanlı erişim kontrolü (RBAC) bağımlılıkları.

- Misafire açık uç nokta:  kullanici: OpsiyonelKullanici  (misafirde None)
- Giriş yapmış herkes:     kullanici: GirisYapan
- Belirli roller:          dependencies=[Depends(rol_gerekli("admin"))]
- Mekân yönetimi:          mekan: YonetilenMekan  (yolda {mekan_id} olmalı)
"""

from collections.abc import Callable
from typing import Annotated

from fastapi import Depends, HTTPException, Path, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Kullanici, Mekan
from app.schemas.kullanici import Rol
from app.services.guvenlik import token_coz

Db = Annotated[Session, Depends(get_db)]
KayitId = Annotated[int, Path(ge=1, le=2_147_483_647)]  # PostgreSQL INTEGER sınırı

_bearer = HTTPBearer(auto_error=False)


def _oturum_hatasi(mesaj: str) -> HTTPException:
    return HTTPException(
        status.HTTP_401_UNAUTHORIZED, mesaj, headers={"WWW-Authenticate": "Bearer"}
    )


def opsiyonel_kullanici(
    db: Db, kimlik: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer)]
) -> Kullanici | None:
    """Token yoksa None (misafir). Token varsa ama geçersizse 401."""
    if kimlik is None:
        return None
    kullanici_id = token_coz(kimlik.credentials)
    kullanici = db.get(Kullanici, kullanici_id) if kullanici_id is not None else None
    if kullanici is None:
        raise _oturum_hatasi("Oturum geçersiz veya süresi dolmuş.")
    return kullanici


OpsiyonelKullanici = Annotated[Kullanici | None, Depends(opsiyonel_kullanici)]


def giris_yapan(kullanici: OpsiyonelKullanici) -> Kullanici:
    if kullanici is None:
        raise _oturum_hatasi("Bu işlem için giriş yapmalısın.")
    return kullanici


GirisYapan = Annotated[Kullanici, Depends(giris_yapan)]


def rol_gerekli(*roller: Rol) -> Callable[..., Kullanici]:
    def kontrol(kullanici: GirisYapan) -> Kullanici:
        if kullanici.rol not in roller:
            raise HTTPException(status.HTTP_403_FORBIDDEN, "Bu işlem için yetkin yok.")
        return kullanici

    return kontrol


def yonetilen_mekan(
    mekan_id: KayitId,
    db: Db,
    kullanici: Annotated[Kullanici, Depends(rol_gerekli("mod", "admin"))],
) -> Mekan:
    """Admin her mekânı, mod yalnızca sahibi olduğu mekânı yönetebilir."""
    mekan = db.get(Mekan, mekan_id)
    if mekan is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")
    if kullanici.rol != "admin" and mekan.sahip_id != kullanici.kullanici_id:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Bu mekânı yönetme yetkin yok.")
    return mekan


YonetilenMekan = Annotated[Mekan, Depends(yonetilen_mekan)]
