from datetime import datetime

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    SmallInteger,
    String,
    Text,
    UniqueConstraint,
    func,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class YorumPuan(Base):
    __tablename__ = "yorum_puanlar"
    __table_args__ = (
        UniqueConstraint("mekan_id", "kullanici_id"),  # Bir mekâna kişi başı tek yorum
        CheckConstraint("puan BETWEEN 1 AND 5", name="puan"),
        CheckConstraint("durum IN ('yayinda', 'gizli')", name="durum"),
    )

    yorum_id: Mapped[int] = mapped_column(primary_key=True)
    mekan_id: Mapped[int] = mapped_column(ForeignKey("mekanlar.mekan_id", ondelete="CASCADE"))
    kullanici_id: Mapped[int] = mapped_column(
        ForeignKey("kullanicilar.kullanici_id", ondelete="CASCADE"), index=True
    )
    puan: Mapped[int] = mapped_column(SmallInteger)
    yorum_metni: Mapped[str | None] = mapped_column(Text)
    foto_url: Mapped[str | None] = mapped_column(String(500))
    tarih: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    durum: Mapped[str] = mapped_column(String(10), server_default="yayinda")
    isletme_yaniti: Mapped[str | None] = mapped_column(Text)
    yanit_tarihi: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class YorumRaporu(Base):
    __tablename__ = "yorum_raporlari"
    __table_args__ = (
        UniqueConstraint("yorum_id", "raporlayan_id"),
        CheckConstraint("durum IN ('beklemede', 'incelendi')", name="durum"),
    )

    rapor_id: Mapped[int] = mapped_column(primary_key=True)
    yorum_id: Mapped[int] = mapped_column(ForeignKey("yorum_puanlar.yorum_id", ondelete="CASCADE"))
    raporlayan_id: Mapped[int] = mapped_column(
        ForeignKey("kullanicilar.kullanici_id", ondelete="CASCADE"), index=True
    )
    sebep: Mapped[str] = mapped_column(String(255))
    durum: Mapped[str] = mapped_column(String(10), server_default="beklemede")
    tarih: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
