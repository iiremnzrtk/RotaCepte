"""İlk admin hesabını .env bilgileriyle açar: python -m app.admin_olustur

Sistemde admin varsa hiçbir şey yapmaz.
"""

from datetime import UTC, datetime

from pydantic import ValidationError
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import Settings, settings
from app.database import SessionLocal
from app.models import Kullanici
from app.schemas.kullanici import KayitIstegi
from app.services.guvenlik import parola_hashle
from app.services.kullanici import eposta_ile_bul


def admin_olustur(db: Session, ayarlar: Settings) -> bool:
    """Admin açıldıysa True, zaten varsa False döndürür. Commit çağırana aittir."""
    if db.scalar(select(Kullanici.kullanici_id).where(Kullanici.rol == "admin").limit(1)):
        return False
    try:
        bilgi = KayitIstegi(
            ad_soyad=ayarlar.admin_ad_soyad,
            eposta=ayarlar.admin_eposta,
            parola=ayarlar.admin_parola,
            kvkk_onay=True,
        )
    except ValidationError as hata:
        # Hatanın kendisi yazdırılmaz; girilen değerleri içerir.
        alanlar = ", ".join(f"ADMIN_{e['loc'][0]}".upper() for e in hata.errors())
        raise SystemExit(
            f".env içinde eksik veya geçersiz: {alanlar} (parola 8-128 karakter)"
        ) from None
    # Var olan hesap yükseltilmez: bu e-postayla başkası kayıt olmuş olabilir.
    if eposta_ile_bul(db, bilgi.eposta):
        raise SystemExit("ADMIN_EPOSTA zaten kayıtlı bir hesaba ait; başka bir e-posta yaz.")
    db.add(
        Kullanici(
            ad_soyad=bilgi.ad_soyad,
            eposta=bilgi.eposta,
            sifre_hash=parola_hashle(bilgi.parola.get_secret_value()),
            rol="admin",
            kvkk_onay_tarihi=datetime.now(UTC),
        )
    )
    db.flush()
    return True


if __name__ == "__main__":
    with SessionLocal.begin() as oturum:
        acildi = admin_olustur(oturum, settings)
    print("Admin hesabı açıldı." if acildi else "Zaten bir admin var, değişiklik yapılmadı.")
