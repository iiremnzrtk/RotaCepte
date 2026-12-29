from datetime import UTC, datetime

from fastapi import APIRouter, HTTPException, status
from sqlalchemy.exc import IntegrityError

from app.models import Kullanici
from app.schemas.kullanici import GirisIstegi, KayitIstegi, KullaniciYaniti, TokenYaniti
from app.services.guvenlik import parola_dogru, parola_hashle, token_uret
from app.services.kullanici import eposta_ile_bul
from app.yetki import Db

router = APIRouter(prefix="/auth", tags=["kimlik"])


@router.post("/register", status_code=status.HTTP_201_CREATED, response_model=KullaniciYaniti)
def kayit_ol(istek: KayitIstegi, db: Db) -> Kullanici:
    if not istek.kvkk_onay:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST, "KVKK aydınlatma metni onaylanmadan kayıt yapılamaz."
        )
    kullanici = Kullanici(
        ad_soyad=istek.ad_soyad,
        eposta=istek.eposta,
        sifre_hash=parola_hashle(istek.parola.get_secret_value()),
        tercih_dili=istek.tercih_dili,
        rol="turist",
        kvkk_onay_tarihi=datetime.now(UTC),
    )
    db.add(kullanici)
    try:
        db.commit()
    except IntegrityError as hata:
        db.rollback()
        raise HTTPException(status.HTTP_409_CONFLICT, "Bu e-posta zaten kayıtlı.") from hata
    return kullanici


@router.post("/login")
def giris_yap(istek: GirisIstegi, db: Db) -> TokenYaniti:
    kullanici = eposta_ile_bul(db, istek.eposta)
    sifre_hash = kullanici.sifre_hash if kullanici else None
    if not parola_dogru(istek.parola.get_secret_value(), sifre_hash):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "E-posta veya parola hatalı.")
    return TokenYaniti(access_token=token_uret(kullanici.kullanici_id))
