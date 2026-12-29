"""Kullanıcı başına istek sınırı.

Sayaçlar bellekte tutulur: tek sunucu süreci içindir, yeniden başlatınca sıfırlanır.
"""

import math
import time
from collections import deque
from threading import Lock

from fastapi import HTTPException, status

from app.config import settings
from app.yetki import GirisYapan

PENCERE_SN = 60
_istekler: dict[tuple[str, int], deque[float]] = {}
_kilit = Lock()


def sifirla() -> None:
    with _kilit:
        _istekler.clear()


def _bekleme_suresi(anahtar: tuple[str, int], sinir: int) -> float | None:
    """İsteği sayar. Sınır aşıldıysa saymaz, beklenecek saniyeyi döndürür."""
    simdi = time.monotonic()
    with _kilit:
        # Son istekleri eskimiş kullanıcılar bellekte birikmesin.
        if len(_istekler) > 10_000:
            for eski in [a for a, z in _istekler.items() if z[-1] <= simdi - PENCERE_SN]:
                del _istekler[eski]
        zamanlar = _istekler.get(anahtar, deque())
        while zamanlar and zamanlar[0] <= simdi - PENCERE_SN:
            zamanlar.popleft()
        if len(zamanlar) >= sinir:
            return zamanlar[0] + PENCERE_SN - simdi
        zamanlar.append(simdi)
        _istekler[anahtar] = zamanlar
        return None


def hiz_siniri(ad: str):
    """Uç nokta bağımlılığı: dependencies=[Depends(hiz_siniri("chat"))]. Giriş de zorunlu olur."""

    def kontrol(kullanici: GirisYapan) -> None:
        bekle = _bekleme_suresi((ad, kullanici.kullanici_id), settings.ai_dakika_siniri)
        if bekle is not None:
            raise HTTPException(
                status.HTTP_429_TOO_MANY_REQUESTS,
                "Çok sık istek gönderdin. Biraz bekleyip tekrar dene.",
                headers={"Retry-After": str(max(1, math.ceil(bekle)))},
            )

    return kontrol
