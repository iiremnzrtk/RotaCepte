"""Konum duyarlı çok dilli sesli rehber (TTS) önbellekleme ve konuşmadan metne (STT) servisleri."""

import io
import json
import logging
import wave
from pathlib import Path

from fastapi import HTTPException, status
from google.genai import types
from pydantic import BaseModel
from sqlalchemy.orm import Session

from app.config import settings
from app.models import Mekan
from app.schemas.rota import SesliRehberYaniti, SttYaniti
from app.services import gemini
from app.services.gemini import AIHatasi, Ileti

log = logging.getLogger(__name__)

_MAKS_SES_BOYUTU = 10 * 1024 * 1024  # 10 MB
DESTEKLENEN_DILLER = frozenset(
    {"tr", "en", "de", "fr", "es", "it", "ar", "ru", "ja", "ko", "zh", "pt", "nl"}
)


class _RehberMetni(BaseModel):
    metin: str


def dil_dogrula(dil: str) -> str:
    """Desteklenen ISO 639-1 dil kodunu doğrular; uydurma kodları 422 ile reddeder."""
    temiz = dil.strip().lower()
    if temiz not in DESTEKLENEN_DILLER:
        raise HTTPException(
            status.HTTP_422_UNPROCESSABLE_CONTENT,
            f"Desteklenmeyen dil kodu: '{dil}'. Desteklenenler: {', '.join(sorted(DESTEKLENEN_DILLER))}",
        )
    return temiz


def ses_dosyasi_yolu(mekan_id: int, dil: str) -> Path:
    guvenli_dil = dil_dogrula(dil)
    return settings.ses_rehber_dizini / f"mekan_{mekan_id}_{guvenli_dil}.wav"


def _meta_dosyasi_yolu(mekan_id: int, dil: str) -> Path:
    guvenli_dil = dil_dogrula(dil)
    return settings.ses_rehber_dizini / f"mekan_{mekan_id}_{guvenli_dil}.json"


def _pcm_wav_paketle(pcm_veri: bytes, ornekleme: int = 24000) -> bytes:
    tampon = io.BytesIO()
    with wave.open(tampon, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(ornekleme)
        wav.writeframes(pcm_veri)
    return tampon.getvalue()


def _rehber_metni_uret(mekan: Mekan, dil: str) -> str:
    istem = (
        f"{mekan.mekan_adi} hakkında turistler için {dil} dilinde 2-3 cümlelik kısa, akıcı bir "
        f"sesli rehber anlatımı yaz. Adres: {mekan.adres or 'Belirtilmemiş'}. "
        f"Bilgi: {mekan.aciklama or 'Tarihi ve kültürel durak.'}"
    )
    sonuc = gemini.json_uret(
        _RehberMetni,
        talimat="Turistler için kısa sesli rehber metni üret.",
        iletiler=[Ileti("kullanici", istem)],
        max_token=512,
        zaman_asimi_sn=12,
        yedek_sn=None,
    )
    return sonuc.metin.strip()


def _tts_wav_uret(metin: str) -> bytes:
    """Gemini TTS ile gerçek konuşma sesi (WAV) üretir; hata hâlinde AIHatasi yükseltir."""
    istemci = gemini._istemci()
    try:
        yanit = istemci.models.generate_content(
            model=settings.gemini_tts_model,
            contents=metin,
            config=types.GenerateContentConfig(
                response_modalities=["AUDIO"],
                speech_config=types.SpeechConfig(
                    voice_config=types.VoiceConfig(
                        prebuilt_voice_config=types.PrebuiltVoiceConfig(voice_name="Kore")
                    )
                ),
            ),
        )
        for aday in yanit.candidates or []:
            for parca in (aday.content.parts if aday.content else []) or []:
                inline = getattr(parca, "inline_data", None)
                if inline and inline.data:
                    if inline.mime_type == "audio/wav":
                        return inline.data
                    return _pcm_wav_paketle(inline.data)
    except AIHatasi:
        raise
    except Exception as hata:
        log.error("Gemini TTS hatası: %s", type(hata).__name__)
        raise AIHatasi(502, "Sesli rehber sesi üretilemedi. Tekrar dene.") from hata

    raise AIHatasi(502, "Sesli rehber için ses verisi alınamadı.")


def sesli_rehber_getir_veya_uret(db: Session, mekan_id: int, dil: str) -> SesliRehberYaniti:
    """Mekân ve dil bazında sesli rehberi döndürür; daha önce üretildiyse önbellekten okur."""
    guvenli_dil = dil_dogrula(dil)
    mekan = db.get(Mekan, mekan_id)
    if mekan is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")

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

    db.commit()  # Gemini beklenirken veritabanı bağlantısı havuza dönsün.
    metin = _rehber_metni_uret(mekan, guvenli_dil)
    wav_baytlari = _tts_wav_uret(metin)

    settings.ses_rehber_dizini.mkdir(parents=True, exist_ok=True)
    ses_yolu.write_bytes(wav_baytlari)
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
    """Ses dosyasını Gemini üzerinden metne dönüştürür; hata hâlinde AIHatasi yükseltir."""
    guvenli_dil = dil_dogrula(dil)
    if not ses_baytlari:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Boş ses dosyası gönderilemez.")
    if len(ses_baytlari) > _MAKS_SES_BOYUTU:
        raise HTTPException(
            status.HTTP_413_CONTENT_TOO_LARGE, "Ses dosyası 10 MB sınırını aşamaz."
        )

    istemci = gemini._istemci()
    try:
        yanit = istemci.models.generate_content(
            model=settings.gemini_model,
            contents=[
                f"Bu ses kaydını {guvenli_dil} dilinde yalnızca metne dök.",
                types.Part.from_bytes(data=ses_baytlari, mime_type=mime_tipi or "audio/wav"),
            ],
        )
        metin = (yanit.text or "").strip()
        if not metin:
            raise ValueError("Boş STT yanıtı")
        return SttYaniti(metin=metin, dil=guvenli_dil, kaynak="gemini")
    except AIHatasi:
        raise
    except Exception as hata:
        log.error("Gemini STT hatası: %s", type(hata).__name__)
        raise AIHatasi(502, "Ses kaydı metne çevrilemedi. Tekrar dene.") from hata
