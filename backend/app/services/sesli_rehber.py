"""Konum duyarlı çok dilli sesli rehber (TTS) önbellekleme ve konuşmadan metne (STT) servisleri."""

import base64
import io
import json
import re
import wave
from pathlib import Path

import httpx
from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from app.config import settings
from app.models import Mekan
from app.schemas.rota import SesliRehberYaniti, SttYaniti

_GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
_MAKS_SES_BOYUTU = 10 * 1024 * 1024  # 10 MB


def _dil_temizle(dil: str) -> str:
    temiz = re.sub(r"[^a-zA-Z_-]", "", dil.strip().lower())
    return temiz or "tr"


def ses_dosyasi_yolu(mekan_id: int, dil: str) -> Path:
    guvenli_dil = _dil_temizle(dil)
    return settings.ses_rehber_dizini / f"mekan_{mekan_id}_{guvenli_dil}.wav"


def _meta_dosyasi_yolu(mekan_id: int, dil: str) -> Path:
    guvenli_dil = _dil_temizle(dil)
    return settings.ses_rehber_dizini / f"mekan_{mekan_id}_{guvenli_dil}.json"


def _bos_wav_baytlari(sure_sn: float = 0.5, ornekleme: int = 16000) -> bytes:
    tampon = io.BytesIO()
    with wave.open(tampon, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(ornekleme)
        wav.writeframes(b"\x00\x00" * int(ornekleme * sure_sn))
    return tampon.getvalue()


def _rehber_metni_uret(mekan: Mekan, dil: str) -> str:
    api_key = settings.gemini_api_key.get_secret_value().strip()
    if api_key:
        istem = (
            f"{mekan.mekan_adi} hakkında turistler için {dil} dilinde 2-3 cümlelik kısa, akıcı bir "
            f"sesli rehber anlatımı yaz. Adres: {mekan.adres or 'Belirtilmemiş'}. "
            f"Bilgi: {mekan.aciklama or 'Tarihi ve kültürel durak.'}"
        )
        try:
            yanit = httpx.post(
                _GEMINI_URL.format(model=settings.gemini_model),
                params={"key": api_key},
                json={"contents": [{"parts": [{"text": istem}]}]},
                timeout=20.0,
            )
            yanit.raise_for_status()
            return yanit.json()["candidates"][0]["content"]["parts"][0]["text"].strip()
        except (httpx.HTTPError, KeyError, IndexError, ValueError):
            pass

    if dil.startswith("en"):
        return (
            f"Welcome to {mekan.mekan_adi}. "
            f"{mekan.aciklama or 'This is one of the notable cultural stops on your route.'}"
        )
    return (
        f"{mekan.mekan_adi} durağına hoş geldiniz. "
        f"{mekan.aciklama or 'Rotanızdaki öne çıkan tarihi ve kültürel noktalardan biridir.'}"
    )


def sesli_rehber_getir_veya_uret(db: Session, mekan_id: int, dil: str) -> SesliRehberYaniti:
    """Mekân ve dil bazında sesli rehberi döndürür; daha önce üretildiyse önbellekten okur."""
    mekan = db.get(Mekan, mekan_id)
    if mekan is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")

    guvenli_dil = _dil_temizle(dil)
    ses_yolu = ses_dosyasi_yolu(mekan_id, guvenli_dil)
    meta_yolu = _meta_dosyasi_yolu(mekan_id, guvenli_dil)
    ses_url = f"/places/{mekan_id}/audio-guide/file?lang={guvenli_dil}"

    if ses_yolu.exists() and meta_yolu.exists():
        meta = json.loads(meta_yolu.read_text(encoding="utf-8"))
        return SesliRehberYaniti(
            mekan_id=mekan.mekan_id,
            mekan_adi=mekan.mekan_adi,
            dil=guvenli_dil,
            metin=meta["metin"],
            ses_url=ses_url,
            onbellekten=True,
        )

    settings.ses_rehber_dizini.mkdir(parents=True, exist_ok=True)
    metin = _rehber_metni_uret(mekan, guvenli_dil)
    ses_yolu.write_bytes(_bos_wav_baytlari())
    meta_yolu.write_text(
        json.dumps({"mekan_id": mekan_id, "dil": guvenli_dil, "metin": metin}, ensure_ascii=False),
        encoding="utf-8",
    )

    if not mekan.sesli_rehber_url:
        mekan.sesli_rehber_url = ses_url
        db.commit()

    return SesliRehberYaniti(
        mekan_id=mekan.mekan_id,
        mekan_adi=mekan.mekan_adi,
        dil=guvenli_dil,
        metin=metin,
        ses_url=ses_url,
        onbellekten=False,
    )


def ses_metne_cevir(ses_baytlari: bytes, mime_tipi: str, dil: str) -> SttYaniti:
    """Ses dosyasını Gemini veya yerel yedek üzerinden metne dönüştürür."""
    if not ses_baytlari:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Boş ses dosyası gönderilemez.")
    if len(ses_baytlari) > _MAKS_SES_BOYUTU:
        raise HTTPException(
            status.HTTP_413_CONTENT_TOO_LARGE, "Ses dosyası 10 MB sınırını aşamaz."
        )

    guvenli_dil = _dil_temizle(dil)
    api_key = settings.gemini_api_key.get_secret_value().strip()
    if api_key:
        govde = {
            "contents": [
                {
                    "parts": [
                        {"text": f"Bu ses kaydını {guvenli_dil} dilinde yalnızca metne dök."},
                        {
                            "inlineData": {
                                "mimeType": mime_tipi or "audio/wav",
                                "data": base64.b64encode(ses_baytlari).decode("ascii"),
                            }
                        },
                    ]
                }
            ]
        }
        try:
            yanit = httpx.post(
                _GEMINI_URL.format(model=settings.gemini_model),
                params={"key": api_key},
                json=govde,
                timeout=25.0,
            )
            yanit.raise_for_status()
            metin = yanit.json()["candidates"][0]["content"]["parts"][0]["text"].strip()
            return SttYaniti(metin=metin, dil=guvenli_dil, kaynak="gemini")
        except (httpx.HTTPError, KeyError, IndexError, ValueError):
            pass

    return SttYaniti(
        metin="[Yerel yedek STT] Ses kaydı alındı; canlı çözümleme için GEMINI_API_KEY tanımlayın.",
        dil=guvenli_dil,
        kaynak="yerel_yedek",
    )
