from fastapi import APIRouter, HTTPException, Query, status
from fastapi.responses import FileResponse

from app.schemas.rota import SesliRehberYaniti
from app.services.sesli_rehber import ses_dosyasi_yolu, sesli_rehber_getir_veya_uret
from app.yetki import Db, KayitId, OpsiyonelKullanici

router = APIRouter(prefix="/places", tags=["sesli-rehber"])


@router.get("/{mekan_id}/audio-guide", response_model=SesliRehberYaniti)
def sesli_rehber(
    mekan_id: KayitId,
    db: Db,
    kullanici: OpsiyonelKullanici,
    lang: str = Query(default="tr", min_length=2, max_length=10),
):
    """Mekân ve dil bazında sesli rehber metni ile ses URL'sini döndürür (önbellekli)."""
    _ = kullanici
    return sesli_rehber_getir_veya_uret(db, mekan_id, lang)


@router.get("/{mekan_id}/audio-guide/file")
def sesli_rehber_dosyasi(
    mekan_id: KayitId,
    db: Db,
    lang: str = Query(default="tr", min_length=2, max_length=10),
):
    """Önbelleğe alınmış sesli rehber WAV dosyasını sunar."""
    sesli_rehber_getir_veya_uret(db, mekan_id, lang)
    yol = ses_dosyasi_yolu(mekan_id, lang)
    if not yol.exists():
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Ses dosyası bulunamadı.")
    return FileResponse(yol, media_type="audio/wav", filename=yol.name)
