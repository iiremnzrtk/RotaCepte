from sqlalchemy import CheckConstraint, Double, ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class UlasimHatti(Base):
    __tablename__ = "ulasim_hatlari"
    __table_args__ = (
        CheckConstraint("arac_turu IN ('otobus', 'metro', 'tren')", name="arac_turu"),
        CheckConstraint("durak_enlem BETWEEN -90 AND 90", name="durak_enlem"),
        CheckConstraint("durak_boylam BETWEEN -180 AND 180", name="durak_boylam"),
    )

    hat_id: Mapped[int] = mapped_column(primary_key=True)
    mekan_id: Mapped[int] = mapped_column(
        ForeignKey("mekanlar.mekan_id", ondelete="CASCADE"), index=True
    )
    arac_turu: Mapped[str] = mapped_column(String(10))
    hat_kodu: Mapped[str] = mapped_column(String(30))
    durak_adi: Mapped[str] = mapped_column(String(100))
    durak_enlem: Mapped[float] = mapped_column(Double)
    durak_boylam: Mapped[float] = mapped_column(Double)
    aktarma_bilgisi: Mapped[str | None] = mapped_column(String(255))
