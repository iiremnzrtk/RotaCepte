from datetime import datetime
from typing import Annotated, Literal

from pydantic import (
    AfterValidator,
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    SecretStr,
    StringConstraints,
)

Rol = Literal["turist", "mod", "admin"]
Eposta = Annotated[EmailStr, Field(max_length=150), AfterValidator(str.lower)]
# ISO 639-1 dil kodu: tr, en, de ...
DilKodu = Annotated[str, StringConstraints(pattern=r"^[a-z]{2}$")]
AdSoyad = Annotated[
    str,
    StringConstraints(
        strip_whitespace=True, min_length=2, max_length=100, pattern=r"^[^\x00-\x1f\x7f]+$"
    ),
]


def _utf8_olmali(parola: SecretStr) -> SecretStr:
    try:
        parola.get_secret_value().encode()
    except UnicodeEncodeError:
        raise ValueError("Parola geçersiz karakter içeriyor.") from None
    return parola


Parola = Annotated[SecretStr, Field(max_length=128), AfterValidator(_utf8_olmali)]


class KayitIstegi(BaseModel):
    ad_soyad: AdSoyad
    eposta: Eposta
    parola: Parola = Field(min_length=8)
    tercih_dili: DilKodu = "tr"
    kvkk_onay: bool


class GirisIstegi(BaseModel):
    eposta: Eposta
    parola: Parola


class TokenYaniti(BaseModel):
    access_token: str
    token_type: Literal["bearer"] = "bearer"


class DilGuncelleme(BaseModel):
    tercih_dili: DilKodu


class RolGuncelleme(BaseModel):
    rol: Rol


class KullaniciYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    kullanici_id: int
    ad_soyad: str
    eposta: str
    tercih_dili: str
    rol: Rol
    kvkk_onay_tarihi: datetime
    kayit_tarihi: datetime
