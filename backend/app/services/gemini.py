"""Google Gemini istemcisi. Yapay zekâ kullanan her servis json_uret fonksiyonunu çağırır."""

import logging
import time
from collections.abc import Callable, Sequence
from concurrent.futures import FIRST_COMPLETED, ThreadPoolExecutor, wait
from functools import lru_cache
from threading import Lock
from typing import Literal, NamedTuple, TypeVar

from google import genai
from google.genai import types
from google.genai._interactions import APIError, APITimeoutError, RateLimitError
from pydantic import BaseModel, ValidationError

from app.config import settings

log = logging.getLogger(__name__)

Cikti = TypeVar("Cikti", bound=BaseModel)


class Ileti(NamedTuple):
    rol: Literal["kullanici", "asistan"]
    metin: str


class AIHatasi(Exception):
    """Kullanıcıya gösterilebilir yapay zekâ hatası; app.main HTTP yanıtına çevirir."""

    def __init__(self, kod: int, mesaj: str, bekle_sn: int | None = None) -> None:
        super().__init__(mesaj)
        self.kod = kod
        self.mesaj = mesaj
        self.bekle_sn = bekle_sn


_istemci_kilidi = Lock()


def _istemci() -> genai.Client:
    # lru_cache eşzamanlı ilk çağrılarda iki istemci açar; atılanı kapanırken isteği düşürür.
    with _istemci_kilidi:
        return _istemci_olustur()


@lru_cache
def _istemci_olustur() -> genai.Client:
    anahtar = settings.gemini_api_key.get_secret_value()
    if not anahtar:
        raise AIHatasi(503, "Yapay zekâ servisi henüz yapılandırılmamış.")
    return genai.Client(
        api_key=anahtar,
        http_options=types.HttpOptions(
            retry_options=types.HttpRetryOptions(
                attempts=2, initial_delay=0.3, max_delay=1, http_status_codes=[500, 502, 503]
            )
        ),
    )


_havuz = ThreadPoolExecutor(max_workers=32, thread_name_prefix="gemini")
Sonuc = TypeVar("Sonuc")


def _yarisla(istek: Callable[[], Sonuc], sure_sn: float, yedek_sn: float | None) -> Sonuc:
    """İsteği toplamda en çok sure_sn bekler; aşılırsa TimeoutError.

    Gemini çoğu isteği 1 saniyede, bazılarını 10 saniyeyi aşan sürede yanıtlıyor. yedek_sn içinde
    yanıt gelmezse aynı istek bir kez daha gönderilir, ilk başarılı yanıt kullanılır.
    """
    bitis = time.monotonic() + sure_sn
    bekleyen = {_havuz.submit(istek)}
    if yedek_sn is not None and yedek_sn < sure_sn:
        biten, bekleyen = wait(bekleyen, timeout=yedek_sn)
        if biten:
            return biten.pop().result()
        bekleyen.add(_havuz.submit(istek))
    while True:
        biten, bekleyen = wait(
            bekleyen, timeout=max(0, bitis - time.monotonic()), return_when=FIRST_COMPLETED
        )
        if not biten:
            for i in bekleyen:
                i.cancel()
            raise TimeoutError
        for i in biten:
            if i.exception() is None:
                return i.result()
        if not bekleyen:
            return biten.pop().result()  # hepsi başarısız: hatayı yükseltir


def _semayi_duzlestir(sema: dict) -> dict:
    """Pydantic $defs/$ref referanslarını açarak Gemini responseSchema ile uyumlu hâle getirir."""
    tanimlar = sema.get("$defs", {})

    def _coz(dugum):
        if isinstance(dugum, list):
            return [_coz(x) for x in dugum]
        if not isinstance(dugum, dict):
            return dugum
        if "$ref" in dugum:
            ref_adi = dugum["$ref"].rsplit("/", 1)[-1]
            if ref_adi in tanimlar:
                return _coz(dict(tanimlar[ref_adi]))
        return {k: _coz(v) for k, v in dugum.items() if k != "$defs"}

    return _coz(sema)


def json_uret(
    sema: type[Cikti],
    *,
    talimat: str,
    iletiler: Sequence[Ileti],
    max_token: int = 1024,
    zaman_asimi_sn: float = 10,
    yedek_sn: float | None = 1.5,
) -> Cikti:
    """Gemini'den `sema` biçiminde yanıt alır. Her türlü başarısızlıkta AIHatasi yükseltir.

    Uzun süren üretimlerde yedek_sn=None ver, yoksa her istek iki kez gönderilir.
    """
    istemci = _istemci()
    adimlar = [
        {
            "type": "user_input" if i.rol == "kullanici" else "model_output",
            "content": [{"type": "text", "text": i.metin}],
        }
        for i in iletiler
    ]

    def istek():
        return istemci.interactions.create(
            model=settings.gemini_model,
            system_instruction=talimat,
            input=adimlar,
            response_format={
                "type": "text",
                "mime_type": "application/json",
                "schema": _semayi_duzlestir(sema.model_json_schema()),
            },
            generation_config={"thinking_level": "minimal", "max_output_tokens": max_token},
            store=False,  # KVKK: konuşma Google tarafında saklanmasın (varsayılanı True).
            timeout=zaman_asimi_sn,
        )

    try:
        yanit = _yarisla(istek, zaman_asimi_sn, yedek_sn)
    except RateLimitError as hata:
        log.warning("Gemini kotası doldu")
        raise AIHatasi(503, "Yapay zekâ servisi şu an yoğun. Biraz sonra dene.", 30) from hata
    except (APITimeoutError, TimeoutError) as hata:
        log.warning("Gemini zaman aşımı")
        raise AIHatasi(504, "Yapay zekâ servisi zamanında yanıt vermedi. Tekrar dene.") from hata
    except APIError as hata:
        log.error("Gemini hatası: %s %s", type(hata).__name__, getattr(hata, "status_code", None))
        raise AIHatasi(502, "Yapay zekâ servisine ulaşılamadı. Tekrar dene.") from hata

    try:
        if yanit.status != "completed":
            raise ValueError(yanit.status)
        return sema.model_validate_json(yanit.output_text or "")
    except (ValidationError, ValueError) as hata:
        # İçerik günlüğe yazılmaz, kişisel bilgi taşıyabilir.
        log.error("Gemini yanıtı kullanılamadı, durum: %s", yanit.status)
        raise AIHatasi(502, "Yapay zekâ geçerli bir yanıt üretemedi. Tekrar dene.") from hata
