from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import delete, select

from app.models import CalismaSaati, Kullanici, Mekan, Spesiyal, YorumPuan
from app.schemas.sosyal_admin import (
    CalismaSaatiGirdisi,
    CalismaSaatiYaniti,
    IsletmeYanitIstegi,
    SpesiyalGirdisi,
    SpesiyalYaniti,
    YorumYaniti,
)
from app.yetki import Db, KayitId, YonetilenMekan, rol_gerekli

router = APIRouter(prefix="/business", tags=["isletme"])


@router.put("/places/{mekan_id}/hours", response_model=list[CalismaSaatiYaniti])
def calisma_saatleri_guncelle(
    saatler: list[CalismaSaatiGirdisi], mekan: YonetilenMekan, db: Db
):
    """İşletme sahibinin mekânına ait haftalık çalışma saatlerini yeniler."""
    gunler = [s.gun for s in saatler]
    if len(gunler) != len(set(gunler)):
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Aynı gün birden fazla kez gönderilemez.")

    db.execute(delete(CalismaSaati).where(CalismaSaati.mekan_id == mekan.mekan_id))
    yeni_kayitlar = [
        CalismaSaati(
            mekan_id=mekan.mekan_id,
            gun=s.gun,
            acilis=None if s.kapali_mi else s.acilis,
            kapanis=None if s.kapali_mi else s.kapanis,
            kapali_mi=s.kapali_mi,
        )
        for s in saatler
    ]
    db.add_all(yeni_kayitlar)
    db.commit()
    return list(
        db.scalars(
            select(CalismaSaati)
            .where(CalismaSaati.mekan_id == mekan.mekan_id)
            .order_by(CalismaSaati.gun)
        ).all()
    )


@router.put("/places/{mekan_id}/specials", response_model=list[SpesiyalYaniti])
def spesiyaller_guncelle(
    spesiyaller: list[SpesiyalGirdisi], mekan: YonetilenMekan, db: Db
):
    """İşletme sahibinin mekânına ait spesiyal listesini yeniler."""
    db.execute(delete(Spesiyal).where(Spesiyal.mekan_id == mekan.mekan_id))
    yeni_kayitlar = [
        Spesiyal(
            mekan_id=mekan.mekan_id,
            ad=s.ad,
            aciklama=s.aciklama,
            fiyat=s.fiyat,
        )
        for s in spesiyaller
    ]
    db.add_all(yeni_kayitlar)
    db.commit()
    return list(
        db.scalars(select(Spesiyal).where(Spesiyal.mekan_id == mekan.mekan_id)).all()
    )


@router.post("/reviews/{yorum_id}/reply", response_model=YorumYaniti)
def yoruma_isletme_yaniti(
    yorum_id: KayitId,
    istek: IsletmeYanitIstegi,
    kullanici: Annotated[Kullanici, Depends(rol_gerekli("mod", "admin"))],
    db: Db,
):
    """İşletme sahibi yalnızca kendi mekânındaki bir yoruma yanıt verebilir."""
    yorum = db.get(YorumPuan, yorum_id)
    if yorum is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Yorum bulunamadı.")

    mekan = db.get(Mekan, yorum.mekan_id)
    if mekan is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Mekân bulunamadı.")
    if kullanici.rol != "admin" and mekan.sahip_id != kullanici.kullanici_id:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Yalnızca kendi mekânına yanıt verebilirsin.")

    yorum.isletme_yaniti = istek.yanit
    yorum.yanit_tarihi = datetime.now(UTC)
    db.commit()
    db.refresh(yorum)
    return yorum
