from typing import Annotated, Literal

from pydantic import BaseModel, Field, StringConstraints, model_validator

from app.schemas.kullanici import DilKodu
from app.schemas.mekan import MekanOzeti


class SohbetIletisi(BaseModel):
    rol: Literal["kullanici", "asistan"]
    metin: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=4000)]


class SohbetIstegi(BaseModel):
    mesaj: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=1000)]
    gecmis: list[SohbetIletisi] = Field(
        default=[],
        max_length=10,
        description="Önceki iletiler, eskiden yeniye. Sunucu saklamaz, uygulama gönderir",
    )
    enlem: float | None = Field(default=None, ge=-90, le=90)
    boylam: float | None = Field(default=None, ge=-180, le=180)
    dil: DilKodu | None = Field(
        default=None, description="Yanıt dili. Boşsa kullanıcının tercih_dili değeri"
    )

    @model_validator(mode="after")
    def konum_tam_olmali(self) -> "SohbetIstegi":
        if (self.enlem is None) != (self.boylam is None):
            raise ValueError("enlem ve boylam birlikte gönderilmelidir.")
        return self


class SohbetYaniti(BaseModel):
    yanit: str
    dil: str
    kaynaklar: list[MekanOzeti] = Field(description="Yanıtta geçen mekânlar, geçiş sırasıyla")


class CeviriIstegi(BaseModel):
    metin: Annotated[
        str, StringConstraints(strip_whitespace=True, min_length=1, max_length=2000)
    ] = Field(description="Yazılı metin veya konuşmadan yazıya dökülmüş metin")
    hedef_dil: DilKodu | None = Field(
        default=None, description="Boşsa kullanıcının tercih_dili değeri"
    )
    kaynak_dil: DilKodu | None = Field(default=None, description="Boşsa otomatik algılanır")


class CeviriYaniti(BaseModel):
    ceviri: str
    kaynak_dil: str = Field(description="Verilen veya algılanan dil")
    hedef_dil: str
