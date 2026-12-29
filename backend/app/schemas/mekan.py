from datetime import time
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.ulasim import HatYaniti

FiyatSegmenti = Literal["1", "2", "3"]


class _Yanit(BaseModel):
    model_config = ConfigDict(from_attributes=True)


class KategoriYaniti(_Yanit):
    kategori_id: int
    kategori_adi: str
    modul_turu: str
    ikon_kodu: str | None


class CalismaSaatiYaniti(_Yanit):
    gun: int = Field(description="1 Pazartesi - 7 Pazar")
    acilis: time | None
    kapanis: time | None = Field(description="Açılıştan küçükse ertesi güne sarkar")
    kapali_mi: bool


class SpesiyalYaniti(_Yanit):
    spesiyal_id: int
    ad: str
    aciklama: str | None
    fiyat: float | None = Field(description="TL")


class _MekanOrtak(_Yanit):
    mekan_id: int
    kategori: KategoriYaniti
    mekan_adi: str
    aciklama: str | None
    adres: str | None
    enlem: float
    boylam: float
    fiyat_segmenti: FiyatSegmenti
    kapak_foto_url: str | None
    ortalama_puan: float = Field(description="Yorumu olmayan mekânda 0")
    yorum_sayisi: int
    sesli_rehber_url: str | None
    calisma_saatleri: list[CalismaSaatiYaniti]


class MekanOzeti(_MekanOrtak):
    mesafe_m: int | None = Field(
        default=None, description="Aranan konuma kuş uçuşu mesafe (metre). Konumsuz aramada null"
    )


class MekanListesi(BaseModel):
    toplam: int = Field(description="Bütün sayfalardaki eşleşme sayısı")
    sayfa: int
    sayfa_boyutu: int
    sonuclar: list[MekanOzeti]


class MekanDetayi(_MekanOrtak):
    spesiyaller: list[SpesiyalYaniti]
    ulasim_hatlari: list[HatYaniti]
