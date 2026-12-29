from datetime import datetime, time
from decimal import Decimal
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator


class YorumOlusturma(BaseModel):
    puan: int = Field(ge=1, le=5)
    yorum_metni: str | None = Field(default=None, max_length=2000)


class YorumGuncelleme(BaseModel):
    puan: int | None = Field(default=None, ge=1, le=5)
    yorum_metni: str | None = Field(default=None, max_length=2000)


class YorumYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    yorum_id: int
    mekan_id: int
    kullanici_id: int
    puan: int
    yorum_metni: str | None = None
    foto_url: str | None = None
    tarih: datetime
    durum: str
    isletme_yaniti: str | None = None
    yanit_tarihi: datetime | None = None


class SayfaliYorumYaniti(BaseModel):
    toplam: int
    sayfa: int
    sayfa_boyutu: int
    ogeler: list[YorumYaniti]


class RaporOlusturma(BaseModel):
    sebep: str = Field(min_length=3, max_length=255)


class RaporYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    rapor_id: int
    yorum_id: int
    raporlayan_id: int
    sebep: str
    durum: str
    tarih: datetime


class CalismaSaatiGirdisi(BaseModel):
    gun: int = Field(ge=1, le=7)
    acilis: time | None = None
    kapanis: time | None = None
    kapali_mi: bool = False

    @model_validator(mode="after")
    def saat_kontrolu(self) -> "CalismaSaatiGirdisi":
        if not self.kapali_mi and (self.acilis is None or self.kapanis is None):
            raise ValueError("Açık günlerde açılış ve kapanış saati zorunludur.")
        return self


class CalismaSaatiYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    saat_id: int
    mekan_id: int
    gun: int
    acilis: time | None = None
    kapanis: time | None = None
    kapali_mi: bool


class SpesiyalGirdisi(BaseModel):
    ad: str = Field(min_length=1, max_length=100)
    aciklama: str | None = Field(default=None, max_length=255)
    fiyat: Decimal | None = Field(default=None, ge=0)


class SpesiyalYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    spesiyal_id: int
    mekan_id: int
    ad: str
    aciklama: str | None = None
    fiyat: Decimal | None = None


class IsletmeYanitIstegi(BaseModel):
    yanit: str = Field(min_length=1, max_length=2000)


class MekanOlusturma(BaseModel):
    kategori_id: int = Field(ge=1)
    sahip_id: int | None = Field(default=None, ge=1)
    mekan_adi: str = Field(min_length=1, max_length=150)
    aciklama: str | None = None
    adres: str | None = Field(default=None, max_length=255)
    enlem: float = Field(ge=-90, le=90)
    boylam: float = Field(ge=-180, le=180)
    fiyat_segmenti: Literal["1", "2", "3"] = "2"
    kapak_foto_url: str | None = Field(default=None, max_length=500)


class MekanGuncelleme(BaseModel):
    kategori_id: int | None = Field(default=None, ge=1)
    sahip_id: int | None = Field(default=None, ge=1)
    mekan_adi: str | None = Field(default=None, min_length=1, max_length=150)
    aciklama: str | None = None
    adres: str | None = Field(default=None, max_length=255)
    enlem: float | None = Field(default=None, ge=-90, le=90)
    boylam: float | None = Field(default=None, ge=-180, le=180)
    fiyat_segmenti: Literal["1", "2", "3"] | None = None
    kapak_foto_url: str | None = Field(default=None, max_length=500)


class MekanYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    mekan_id: int
    kategori_id: int
    sahip_id: int | None = None
    mekan_adi: str
    aciklama: str | None = None
    adres: str | None = None
    enlem: float
    boylam: float
    fiyat_segmenti: str
    kapak_foto_url: str | None = None
    ortalama_puan: Decimal
    yorum_sayisi: int


class UlasimOlusturma(BaseModel):
    mekan_id: int = Field(ge=1)
    arac_turu: Literal["otobus", "metro", "tren"]
    hat_kodu: str = Field(min_length=1, max_length=30)
    durak_adi: str = Field(min_length=1, max_length=100)
    durak_enlem: float = Field(ge=-90, le=90)
    durak_boylam: float = Field(ge=-180, le=180)
    aktarma_bilgisi: str | None = Field(default=None, max_length=255)


class UlasimGuncelleme(BaseModel):
    arac_turu: Literal["otobus", "metro", "tren"] | None = None
    hat_kodu: str | None = Field(default=None, min_length=1, max_length=30)
    durak_adi: str | None = Field(default=None, min_length=1, max_length=100)
    durak_enlem: float | None = Field(default=None, ge=-90, le=90)
    durak_boylam: float | None = Field(default=None, ge=-180, le=180)
    aktarma_bilgisi: str | None = Field(default=None, max_length=255)


class UlasimYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    hat_id: int
    mekan_id: int
    arac_turu: str
    hat_kodu: str
    durak_adi: str
    durak_enlem: float
    durak_boylam: float
    aktarma_bilgisi: str | None = None


class AdminYorumDurumIstegi(BaseModel):
    durum: Literal["yayinda", "gizli"]
