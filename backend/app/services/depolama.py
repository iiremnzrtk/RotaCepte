"""Yorum fotoğrafları için doğrulama, depolama ve KVKK silme yardımcıları."""

import shutil

from fastapi import HTTPException, status

from app.config import settings

_MAKS_FOTO_BOYUTU = 5 * 1024 * 1024  # 5 MB
_IZINLI_MIME = {"image/jpeg": "jpg", "image/jpg": "jpg", "image/png": "png"}


def _uzanti_belirle(veri: bytes, mime_tipi: str | None) -> str:
    if not veri:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Boş dosya yüklenemez.")
    if len(veri) > _MAKS_FOTO_BOYUTU:
        raise HTTPException(status.HTTP_413_CONTENT_TOO_LARGE, "Fotoğraf en fazla 5 MB olabilir.")

    if mime_tipi and mime_tipi.lower() not in _IZINLI_MIME:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST, "Yalnızca JPG ve PNG dosyaları yüklenebilir."
        )
    if veri.startswith(b"\xff\xd8\xff"):
        return "jpg"
    if veri.startswith(b"\x89PNG\r\n\x1a\n"):
        return "png"
    raise HTTPException(status.HTTP_400_BAD_REQUEST, "Geçersiz JPG veya PNG dosya içeriği.")


def yorum_fotografi_yukle(
    kullanici_id: int, yorum_id: int, veri: bytes, mime_tipi: str | None
) -> str:
    """Fotoğrafı doğrular, kaydeder ve erişim URL'sini döndürür."""
    uzanti = _uzanti_belirle(veri, mime_tipi)
    kullanici_klasoru = settings.storage_dizini / str(kullanici_id)
    kullanici_klasoru.mkdir(parents=True, exist_ok=True)
    dosya_adi = f"yorum_{yorum_id}.{uzanti}"
    (kullanici_klasoru / dosya_adi).write_bytes(veri)

    if settings.firebase_storage_bucket:
        return (
            f"https://storage.googleapis.com/{settings.firebase_storage_bucket}"
            f"/review_photos/{kullanici_id}/{dosya_adi}"
        )
    return f"/storage/review_photos/{kullanici_id}/{dosya_adi}"


def kullanici_fotograflarini_sil(kullanici_id: int) -> None:
    """Kullanıcı hesabı silindiğinde depolamadaki tüm yorum fotoğraflarını temizler."""
    kullanici_klasoru = settings.storage_dizini / str(kullanici_id)
    if kullanici_klasoru.exists():
        shutil.rmtree(kullanici_klasoru, ignore_errors=True)
