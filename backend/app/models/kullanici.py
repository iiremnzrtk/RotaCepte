from datetime import datetime

from sqlalchemy import CheckConstraint, DateTime, Index, String, func, text
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class Kullanici(Base):
    __tablename__ = "kullanicilar"
    __table_args__ = (
        CheckConstraint("rol IN ('turist', 'mod', 'admin')", name="rol"),
        # Ali@x.com ile ali@x.com aynı hesap sayılır.
        Index("uq_kullanicilar_eposta_lower", text("lower(eposta)"), unique=True),
    )

    kullanici_id: Mapped[int] = mapped_column(primary_key=True)
    ad_soyad: Mapped[str] = mapped_column(String(100))
    eposta: Mapped[str] = mapped_column(String(150))
    sifre_hash: Mapped[str] = mapped_column(String(255))
    tercih_dili: Mapped[str] = mapped_column(String(10), server_default="tr")
    rol: Mapped[str] = mapped_column(String(10), server_default="turist")
    kvkk_onay_tarihi: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    kayit_tarihi: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
