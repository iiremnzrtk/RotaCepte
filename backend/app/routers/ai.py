from datetime import datetime

from fastapi import APIRouter, Depends

from app.schemas.ai import CeviriIstegi, CeviriYaniti, SohbetIstegi, SohbetYaniti
from app.schemas.mekan import MekanOzeti
from app.services import asistan
from app.services.gemini import Ileti
from app.services.hiz_siniri import hiz_siniri
from app.services.mekan import Konum
from app.yetki import Db, GirisYapan

router = APIRouter(
    prefix="/ai",
    tags=["yapay zeka"],
    responses={
        429: {"description": "Dakikalık istek sınırı aşıldı (Retry-After başlığına bak)"},
        502: {"description": "Yapay zekâ servisi hata verdi"},
        503: {"description": "Yapay zekâ servisi yoğun veya yapılandırılmamış"},
        504: {"description": "Yapay zekâ servisi zamanında yanıt vermedi"},
    },
)


@router.post("/chat", dependencies=[Depends(hiz_siniri("chat"))])
def sohbet(istek: SohbetIstegi, kullanici: GirisYapan, db: Db) -> SohbetYaniti:
    """Turist asistanı. Yalnızca veritabanındaki mekân ve ulaşım kayıtlarına dayanarak yanıtlar."""
    dil = istek.dil or kullanici.tercih_dili
    konum = Konum(istek.enlem, istek.boylam) if istek.enlem is not None else None
    gecmis = [Ileti(i.rol, i.metin) for i in istek.gecmis]

    baglam = asistan.baglam_getir(db, istek.mesaj, gecmis, konum)
    iletiler = asistan.sohbet_iletileri(
        istek.mesaj, gecmis, baglam, datetime.now(asistan.TURKIYE)
    )
    ozetler = {}
    for mekan, mesafe in baglam:
        ozet = MekanOzeti.model_validate(mekan)
        ozet.mesafe_m = None if mesafe is None else round(mesafe)
        ozetler[mekan.mekan_id] = ozet
    db.commit()  # Gemini beklenirken veritabanı bağlantısı havuza dönsün.

    yanit, kaynaklar = asistan.yanitla(iletiler, list(ozetler), dil)
    return SohbetYaniti(yanit=yanit, dil=dil, kaynaklar=[ozetler[i] for i in kaynaklar])


@router.post("/translate", dependencies=[Depends(hiz_siniri("translate"))])
def ceviri(istek: CeviriIstegi, kullanici: GirisYapan, db: Db) -> CeviriYaniti:
    """Yazılı metni veya konuşmanın yazıya dökülmüş hâlini çevirir."""
    hedef = istek.hedef_dil or kullanici.tercih_dili
    db.commit()  # Gemini beklenirken veritabanı bağlantısı havuza dönsün.
    sonuc = asistan.cevir(istek.metin, hedef, istek.kaynak_dil)
    return CeviriYaniti(
        ceviri=sonuc.ceviri,
        kaynak_dil=istek.kaynak_dil or sonuc.kaynak_dil,
        hedef_dil=hedef,
    )
