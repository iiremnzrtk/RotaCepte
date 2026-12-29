from datetime import time
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    Double,
    ForeignKey,
    Index,
    Numeric,
    SmallInteger,
    String,
    Text,
    UniqueConstraint,
    false,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base
from app.models.kategori import Kategori
from app.models.ulasim import UlasimHatti


class Mekan(Base):
    __tablename__ = "mekanlar"
    __table_args__ = (
        CheckConstraint("enlem BETWEEN -90 AND 90", name="enlem"),
        CheckConstraint("boylam BETWEEN -180 AND 180", name="boylam"),
        CheckConstraint("fiyat_segmenti IN ('1', '2', '3')", name="fiyat_segmenti"),
        CheckConstraint("ortalama_puan BETWEEN 0 AND 5", name="ortalama_puan"),
        CheckConstraint("yorum_sayisi >= 0", name="yorum_sayisi"),
        Index(None, "enlem", "boylam"),
    )

    mekan_id: Mapped[int] = mapped_column(primary_key=True)
    kategori_id: Mapped[int] = mapped_column(
        ForeignKey("kategoriler.kategori_id", ondelete="RESTRICT"), index=True
    )
    # İşletme sahibi; hesabını silerse mekân kalır, sahibi boşalır.
    sahip_id: Mapped[int | None] = mapped_column(
        ForeignKey("kullanicilar.kullanici_id", ondelete="SET NULL"), index=True
    )
    mekan_adi: Mapped[str] = mapped_column(String(150))
    aciklama: Mapped[str | None] = mapped_column(Text)
    adres: Mapped[str | None] = mapped_column(String(255))
    enlem: Mapped[float] = mapped_column(Double)
    boylam: Mapped[float] = mapped_column(Double)
    fiyat_segmenti: Mapped[str] = mapped_column(String(1), server_default="2", index=True)
    kapak_foto_url: Mapped[str | None] = mapped_column(String(500))
    # Yorumlardan hesaplanan özetler; listeleme hızlı olsun diye burada tutulur (Faz 9 günceller).
    ortalama_puan: Mapped[Decimal] = mapped_column(Numeric(2, 1), server_default=text("0"))
    yorum_sayisi: Mapped[int] = mapped_column(server_default=text("0"))
    sesli_rehber_url: Mapped[str | None] = mapped_column(String(500))

    kategori: Mapped[Kategori] = relationship()
    calisma_saatleri: Mapped[list["CalismaSaati"]] = relationship(
        cascade="all, delete-orphan", passive_deletes=True, order_by="CalismaSaati.gun"
    )
    spesiyaller: Mapped[list["Spesiyal"]] = relationship(
        cascade="all, delete-orphan", passive_deletes=True
    )
    ulasim_hatlari: Mapped[list[UlasimHatti]] = relationship(
        cascade="all, delete-orphan", passive_deletes=True
    )


class CalismaSaati(Base):
    __tablename__ = "calisma_saatleri"
    __table_args__ = (
        UniqueConstraint("mekan_id", "gun"),
        CheckConstraint("gun BETWEEN 1 AND 7", name="gun"),
        CheckConstraint(
            "kapali_mi OR (acilis IS NOT NULL AND kapanis IS NOT NULL)", name="saat_zorunlu"
        ),
    )

    saat_id: Mapped[int] = mapped_column(primary_key=True)
    mekan_id: Mapped[int] = mapped_column(ForeignKey("mekanlar.mekan_id", ondelete="CASCADE"))
    gun: Mapped[int] = mapped_column(SmallInteger)  # 1 = Pazartesi ... 7 = Pazar
    acilis: Mapped[time | None]
    # Açılıştan küçükse mekân gece yarısından sonra kapanıyor demektir.
    kapanis: Mapped[time | None]
    kapali_mi: Mapped[bool] = mapped_column(server_default=false())


class Spesiyal(Base):
    __tablename__ = "spesiyaller"
    __table_args__ = (CheckConstraint("fiyat >= 0", name="fiyat"),)

    spesiyal_id: Mapped[int] = mapped_column(primary_key=True)
    mekan_id: Mapped[int] = mapped_column(
        ForeignKey("mekanlar.mekan_id", ondelete="CASCADE"), index=True
    )
    ad: Mapped[str] = mapped_column(String(100))
    aciklama: Mapped[str | None] = mapped_column(String(255))
    fiyat: Mapped[Decimal | None] = mapped_column(Numeric(10, 2))
