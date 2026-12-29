from sqlalchemy import String
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class Kategori(Base):
    __tablename__ = "kategoriler"

    kategori_id: Mapped[int] = mapped_column(primary_key=True)
    kategori_adi: Mapped[str] = mapped_column(String(60), unique=True)
    modul_turu: Mapped[str] = mapped_column(String(50))
    ikon_kodu: Mapped[str | None] = mapped_column(String(40))
