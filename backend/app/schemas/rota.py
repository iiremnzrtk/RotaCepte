from datetime import datetime
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field

ButceTipi = Literal["1", "2", "3"]


class RotaUretimIstegi(BaseModel):
    gun_sayisi: int = Field(ge=1, le=30)
    butce: ButceTipi = "2"
    ilgi_alanlari: list[str] = Field(default_factory=list, max_length=15)
    baslangic_saati: str = Field(default="09:00", pattern=r"^\d{2}:\d{2}$")
    dil: str | None = Field(default=None, min_length=2, max_length=10)
    cevrimdisi_paket: bool = False
    sehir: str | None = Field(
        default=None,
        min_length=2,
        max_length=60,
        description="Rotanın ili (ör. İzmir). Boşsa en çok mekânı olan il seçilir",
    )


class SaatlikDurak(BaseModel):
    saat: str = Field(pattern=r"^\d{2}:\d{2}$")
    mekan_id: int | None = None
    mekan_adi: str
    aktivite: str
    sure_dakika: int = Field(ge=15, le=480)
    notlar: str | None = None


class GunlukProgram(BaseModel):
    gun: int = Field(ge=1, le=30)
    tema: str
    duraklar: list[SaatlikDurak]


class AiProgramSemasi(BaseModel):
    rota_basligi: str
    ozet: str
    gunler: list[GunlukProgram]


class RotaYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    rota_id: int
    kullanici_id: int
    rota_basligi: str
    gun_sayisi: int
    butce: str
    ilgi_alanlari: list[str]
    ai_program_json: dict[str, Any]
    cevrimdisi_paket: bool
    olusturma_tarihi: datetime


class CevrimdisiMekanOzeti(BaseModel):
    mekan_id: int
    mekan_adi: str
    adres: str | None = None
    enlem: float
    boylam: float
    fiyat_segmenti: str
    sesli_rehber_url: str | None = None


class CevrimdisiRotaPaketi(BaseModel):
    paket_surumu: str = "1.0"
    indirme_tarihi: datetime
    rota: RotaYaniti
    mekanlar: list[CevrimdisiMekanOzeti]


class SesliRehberYaniti(BaseModel):
    mekan_id: int
    mekan_adi: str
    dil: str
    metin: str
    ses_url: str
    onbellekten: bool


class SttYaniti(BaseModel):
    metin: str
    dil: str
    kaynak: Literal["gemini", "yerel_yedek"]
