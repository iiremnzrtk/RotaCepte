from typing import Annotated

from fastapi import APIRouter, HTTPException, Query, status

from app.models import Mekan
from app.schemas.ulasim import AracTuru, UlasimYaniti
from app.services.ulasim import mekan_hatlari
from app.yetki import Db

router = APIRouter(prefix="/transit", tags=["ulasim"])


@router.get("/route", responses={404: {"description": "Mekân bulunamadı"}})
def mekana_ulasim(
    mekan_id: Annotated[int, Query(ge=1, le=2_147_483_647, description="Hedef mekân")],
    db: Db,
    arac_turu: AracTuru | None = None,
) -> UlasimYaniti:
    """Hedef mekâna giden otobüs, metro ve tren hatları, inilecek durak ve aktarma bilgisi."""
    mekan = db.get(Mekan, mekan_id)
    if mekan is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")
    return UlasimYaniti(
        mekan_id=mekan.mekan_id,
        mekan_adi=mekan.mekan_adi,
        enlem=mekan.enlem,
        boylam=mekan.boylam,
        hatlar=mekan_hatlari(mekan, arac_turu),
    )
