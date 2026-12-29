from fastapi import APIRouter, status

from app.models import Kullanici
from app.schemas.kullanici import DilGuncelleme, KullaniciYaniti
from app.services.kullanici import hesabi_sil
from app.yetki import Db, GirisYapan

router = APIRouter(prefix="/users/me", tags=["kullanici"])


@router.get("", response_model=KullaniciYaniti)
def profil(kullanici: GirisYapan) -> Kullanici:
    return kullanici


@router.patch("/language", response_model=KullaniciYaniti)
def dil_guncelle(istek: DilGuncelleme, kullanici: GirisYapan, db: Db) -> Kullanici:
    kullanici.tercih_dili = istek.tercih_dili
    db.commit()
    return kullanici


@router.delete("", status_code=status.HTTP_204_NO_CONTENT)
def hesap_sil(kullanici: GirisYapan, db: Db) -> None:
    """Hesabı; rota, yorum ve raporlarıyla birlikte kalıcı olarak siler (KVKK)."""
    hesabi_sil(db, kullanici.kullanici_id)
    db.commit()
