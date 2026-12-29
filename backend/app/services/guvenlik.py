"""Parola hashleme (Argon2id) ve JWT."""

from datetime import UTC, datetime, timedelta

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import VerifyMismatchError

from app.config import settings

ALGORITMA = "HS256"
# OWASP'ın önerdiği Argon2id ayarı: 19 MiB bellek, 2 tur.
_hasher = PasswordHasher(memory_cost=19456, time_cost=2, parallelism=1)
_SAHTE_HASH = _hasher.hash("kayitli-olmayan-hesap")


def parola_hashle(parola: str) -> str:
    return _hasher.hash(parola)


def parola_dogru(parola: str, sifre_hash: str | None) -> bool:
    """Hesap yoksa da aynı süreyi harcar; yanıt süresi e-postanın kayıtlı olduğunu ele vermez."""
    try:
        _hasher.verify(sifre_hash or _SAHTE_HASH, parola)
    except VerifyMismatchError:
        return False
    return sifre_hash is not None


def token_uret(kullanici_id: int) -> str:
    # Rol token'a yazılmaz; her istekte veritabanından okunur, değişince hemen geçerli olur.
    simdi = datetime.now(UTC)
    icerik = {
        "sub": str(kullanici_id),
        "iat": simdi,
        "exp": simdi + timedelta(minutes=settings.jwt_sure_dakika),
    }
    return jwt.encode(icerik, settings.jwt_secret.get_secret_value(), algorithm=ALGORITMA)


def token_coz(token: str) -> int | None:
    """Geçerli token'ın kullanici_id değerini, geçersizse None döndürür."""
    try:
        icerik = jwt.decode(
            token,
            settings.jwt_secret.get_secret_value(),
            algorithms=[ALGORITMA],
            options={"require": ["sub", "exp"]},
        )
        return int(icerik["sub"])
    except (jwt.InvalidTokenError, ValueError):
        return None
