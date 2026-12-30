"""temel kategoriler

Kategori ekleyen bir uç nokta yok; bunlar olmadan mekân da eklenemez.

Revision ID: 0003
Revises: 0002
Create Date: 2026-12-30 15:00:00
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op


revision: str = '0003'
down_revision: str | Sequence[str] | None = '0002'
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

# app.seed ile aynı adlar; geçiş sonradan değişmesin diye oradan alınmaz.
KATEGORILER = [
    ("Gastronomi", "gastronomi", "restaurant"),
    ("Gezi & Kültür", "gezi_kultur", "museum"),
    ("Kişisel Bakım", "kisisel_bakim", "content_cut"),
]


def upgrade() -> None:
    # Aynı adlı kategori varsa (ör. örnek veri yüklenmişse) ona dokunulmaz.
    ekle = sa.text(
        "INSERT INTO kategoriler (kategori_adi, modul_turu, ikon_kodu) "
        "VALUES (:ad, :modul, :ikon) ON CONFLICT (kategori_adi) DO NOTHING"
    )
    for ad, modul, ikon in KATEGORILER:
        op.execute(ekle.bindparams(ad=ad, modul=modul, ikon=ikon))


def downgrade() -> None:
    # Mekânı olan kategori silinmez.
    sil = sa.text(
        "DELETE FROM kategoriler k WHERE k.kategori_adi = :ad "
        "AND NOT EXISTS (SELECT 1 FROM mekanlar m WHERE m.kategori_id = k.kategori_id)"
    )
    for ad, _, _ in KATEGORILER:
        op.execute(sil.bindparams(ad=ad))
