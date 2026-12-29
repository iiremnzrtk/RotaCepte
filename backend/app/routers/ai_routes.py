from fastapi import APIRouter, Depends, File, Form, Response, UploadFile, status
from fastapi.concurrency import run_in_threadpool

from app.schemas.rota import (
    CevrimdisiRotaPaketi,
    RotaUretimIstegi,
    RotaYaniti,
    SttYaniti,
)
from app.services.ai_rota import (
    cevrimdisi_paket_hazirla,
    kullanici_rotalarini_listele,
    rota_getir_yetkili,
    rota_olustur,
)
from app.services.hiz_siniri import hiz_siniri
from app.services.sesli_rehber import ses_metne_cevir
from app.yetki import Db, GirisYapan, KayitId

router = APIRouter(tags=["ai-rota"])


@router.post(
    "/ai/routes/generate",
    response_model=RotaYaniti,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(hiz_siniri("routes_generate"))],
)
def ai_rota_uret(istek: RotaUretimIstegi, kullanici: GirisYapan, db: Db):
    """Gün sayısı, bütçe ve ilgi alanlarına göre saatlik AI seyahat rotası üretir."""
    return rota_olustur(db, kullanici, istek)


@router.get("/routes", response_model=list[RotaYaniti])
def rotalarim(kullanici: GirisYapan, db: Db):
    """Giriş yapmış kullanıcının kendi seyahat rotalarını listeler."""
    return kullanici_rotalarini_listele(db, kullanici.kullanici_id)


@router.get("/routes/{rota_id}", response_model=CevrimdisiRotaPaketi)
def rota_detay(
    rota_id: KayitId,
    kullanici: GirisYapan,
    db: Db,
    response: Response,
    download: bool = False,
):
    """Rotayı çevrimdışı paket formatında döndürür; yalnızca rota sahibi erişebilir."""
    rota = rota_getir_yetkili(db, rota_id, kullanici.kullanici_id)
    if download:
        response.headers["Content-Disposition"] = (
            f'attachment; filename="rota-{rota_id}-paket.json"'
        )
    return cevrimdisi_paket_hazirla(db, rota)


@router.post(
    "/ai/stt",
    response_model=SttYaniti,
    dependencies=[Depends(hiz_siniri("stt"))],
)
async def konusmadan_metne(
    kullanici: GirisYapan,
    audio: UploadFile = File(...),
    lang: str = Form(default="tr"),
):
    """Sesli soru-cevap için yüklenen ses kaydını event loop'u bloklamadan metne çevirir."""
    _ = kullanici
    ses_baytlari = await audio.read()
    return await run_in_threadpool(
        ses_metne_cevir, ses_baytlari, audio.content_type or "audio/wav", lang
    )
