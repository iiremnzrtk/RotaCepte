from typing import Literal

from pydantic import BaseModel, Field

AracTuru = Literal["otobus", "metro", "tren"]


class HatYaniti(BaseModel):
    hat_id: int
    arac_turu: AracTuru
    hat_kodu: str
    durak_adi: str
    durak_enlem: float
    durak_boylam: float
    aktarma_bilgisi: str | None
    durak_mesafe_m: int = Field(description="Durak ile mekân arası kuş uçuşu mesafe (metre)")
    yurume_dakika: int = Field(description="Duraktan mekâna tahmini yürüme süresi")


class UlasimYaniti(BaseModel):
    mekan_id: int
    mekan_adi: str
    enlem: float
    boylam: float
    hatlar: list[HatYaniti] = Field(description="Durağı mekâna en yakın olandan başlar")
