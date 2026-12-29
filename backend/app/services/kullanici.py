from collections.abc import Collection

from sqlalchemy import delete, func, select, update
from sqlalchemy.orm import Session

from app.models import Kullanici, Mekan, YorumPuan
from app.services.depolama import kullanici_fotograflarini_sil


def eposta_ile_bul(db: Session, eposta: str) -> Kullanici | None:
    return db.scalar(select(Kullanici).where(func.lower(Kullanici.eposta) == eposta))


def puanlari_yenile(db: Session, mekan_idler: Collection[int]) -> None:
    """Mekânların puan özetini yayındaki yorumlardan yeniden hesaplar. Commit çağırana aittir."""
    if not mekan_idler:
        return
    # Aynı mekânı güncelleyen eşzamanlı istekler sıraya girsin; sıralama kilitlenmeyi önler.
    db.execute(
        select(Mekan.mekan_id)
        .where(Mekan.mekan_id.in_(mekan_idler))
        .order_by(Mekan.mekan_id)
        .with_for_update()
    )
    yayinda = (YorumPuan.mekan_id == Mekan.mekan_id, YorumPuan.durum == "yayinda")
    ortalama = select(func.coalesce(func.round(func.avg(YorumPuan.puan), 1), 0)).where(*yayinda)
    sayi = select(func.count()).select_from(YorumPuan).where(*yayinda)
    db.execute(
        update(Mekan)
        .where(Mekan.mekan_id.in_(mekan_idler))
        .values(
            ortalama_puan=ortalama.correlate(Mekan).scalar_subquery(),
            yorum_sayisi=sayi.correlate(Mekan).scalar_subquery(),
        )
        .execution_options(synchronize_session=False)
    )


def hesabi_sil(db: Session, kullanici_id: int) -> None:
    """Hesabı ve kişisel verileri siler. Commit çağırana aittir.

    Rota, yorum ve raporların silinmesini, sahip_id'nin boşalmasını yabancı anahtarlar yapar.
    """
    # Kilit, silme sürerken bu kullanıcı adına yeni yorum eklenmesini engeller.
    db.execute(
        select(Kullanici.kullanici_id)
        .where(Kullanici.kullanici_id == kullanici_id)
        .with_for_update()
    )
    mekanlar = db.scalars(
        select(YorumPuan.mekan_id).where(YorumPuan.kullanici_id == kullanici_id)
    ).all()
    db.execute(delete(Kullanici).where(Kullanici.kullanici_id == kullanici_id))
    puanlari_yenile(db, mekanlar)
    kullanici_fotograflarini_sil(kullanici_id)
