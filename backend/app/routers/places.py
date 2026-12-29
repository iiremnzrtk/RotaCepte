from typing import Annotated

from fastapi import APIRouter, HTTPException, Query, status

from app.models import Kategori
from app.schemas.mekan import (
    FiyatSegmenti,
    KategoriYaniti,
    MekanDetayi,
    MekanListesi,
    MekanOzeti,
)
from app.services.mekan import Konum, kategorileri_listele, mekan_ara, mekan_getir
from app.services.ulasim import mekan_hatlari
from app.yetki import Db, KayitId

router = APIRouter(tags=["mekan"])


@router.get("/categories", response_model=list[KategoriYaniti])
def kategoriler(db: Db) -> list[Kategori]:
    return kategorileri_listele(db)


@router.get("/places")
def mekanlar(
    db: Db,
    enlem: Annotated[float | None, Query(ge=-90, le=90)] = None,
    boylam: Annotated[float | None, Query(ge=-180, le=180)] = None,
    yaricap_km: Annotated[float, Query(gt=0, le=100, description="Konum verilirse geçerli")] = 10,
    kategori_id: Annotated[int | None, Query(ge=1, le=2_147_483_647)] = None,
    butce: FiyatSegmenti | None = None,
    q: Annotated[
        str | None,
        Query(
            max_length=100,
            pattern=r"^[^\x00]*$",
            description="Ad, açıklama, adres ve spesiyallerde aranır",
        ),
    ] = None,
    sayfa: Annotated[int, Query(ge=1, le=10_000)] = 1,
    sayfa_boyutu: Annotated[int, Query(ge=1, le=100)] = 20,
) -> MekanListesi:
    """Mekân arar. Konum verilirse yakından uzağa, verilmezse puana göre sıralar."""
    if (enlem is None) != (boylam is None):
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST, "enlem ve boylam birlikte gönderilmelidir."
        )
    toplam, satirlar = mekan_ara(
        db,
        konum=Konum(enlem, boylam) if enlem is not None and boylam is not None else None,
        yaricap_km=yaricap_km,
        kategori_id=kategori_id,
        butce=butce,
        q=q,
        limit=sayfa_boyutu,
        offset=(sayfa - 1) * sayfa_boyutu,
    )
    sonuclar = []
    for mekan, mesafe in satirlar:
        ozet = MekanOzeti.model_validate(mekan)
        ozet.mesafe_m = None if mesafe is None else round(mesafe)
        sonuclar.append(ozet)
    return MekanListesi(toplam=toplam, sayfa=sayfa, sayfa_boyutu=sayfa_boyutu, sonuclar=sonuclar)


@router.get("/places/{mekan_id}", responses={404: {"description": "Mekân bulunamadı"}})
def mekan_detayi(mekan_id: KayitId, db: Db) -> MekanDetayi:
    mekan = mekan_getir(db, mekan_id)
    if mekan is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")
    ortak = {
        alan: getattr(mekan, alan) for alan in MekanDetayi.model_fields if alan != "ulasim_hatlari"
    }
    return MekanDetayi.model_validate(ortak | {"ulasim_hatlari": mekan_hatlari(mekan)})
