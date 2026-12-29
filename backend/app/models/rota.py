from datetime import datetime
from typing import Any

from sqlalchemy import CheckConstraint, DateTime, ForeignKey, String, false, func, text
from sqlalchemy.dialects.postgresql import ARRAY, JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class SeyahatRotasi(Base):
    __tablename__ = "seyahat_rotalari"
    __table_args__ = (
        CheckConstraint("gun_sayisi BETWEEN 1 AND 30", name="gun_sayisi"),
        CheckConstraint("butce IN ('1', '2', '3')", name="butce"),
    )

    rota_id: Mapped[int] = mapped_column(primary_key=True)
    kullanici_id: Mapped[int] = mapped_column(
        ForeignKey("kullanicilar.kullanici_id", ondelete="CASCADE"), index=True
    )
    rota_basligi: Mapped[str] = mapped_column(String(150))
    gun_sayisi: Mapped[int]
    butce: Mapped[str] = mapped_column(String(1), server_default="2")  # fiyat_segmenti ile aynı
    ilgi_alanlari: Mapped[list[str]] = mapped_column(ARRAY(String(50)), server_default=text("'{}'"))
    ai_program_json: Mapped[dict[str, Any]] = mapped_column(JSONB)
    cevrimdisi_paket: Mapped[bool] = mapped_column(server_default=false())
    olusturma_tarihi: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
