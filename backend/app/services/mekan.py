import unicodedata
from typing import NamedTuple

from sqlalchemy import ColumnElement, func, or_, select
from sqlalchemy.orm import InstrumentedAttribute, Session, joinedload, selectinload

from app.models import Kategori, Mekan, Spesiyal
from app.services.konum import kaba_kutu, mekan_mesafesi_m

# Arama büyük/küçük harfe ve Türkçe karaktere duyarsızdır: "inkumu" ile "İnkumu" eşleşir.
_HARFLER = ("ÇĞİIÖŞÜÂÎÛçğıöşüâîû", "cgiiosuaiucgiosuaiu")
_CEVIRI = str.maketrans(*_HARFLER)


def _sadelestir(metin: str) -> str:
    return unicodedata.normalize("NFC", metin).translate(_CEVIRI).lower()


def _iceriyor(sutun: InstrumentedAttribute, kelime: str) -> ColumnElement[bool]:
    return func.lower(func.translate(sutun, *_HARFLER)).contains(kelime, autoescape=True)


class Konum(NamedTuple):
    enlem: float
    boylam: float


def kategorileri_listele(db: Session) -> list[Kategori]:
    return list(db.scalars(select(Kategori).order_by(Kategori.kategori_id)))


def mekan_ara(
    db: Session,
    *,
    konum: Konum | None = None,
    yaricap_km: float = 10,
    kategori_id: int | None = None,
    butce: str | None = None,
    q: str | None = None,
    limit: int = 20,
    offset: int = 0,
) -> tuple[int, list[tuple[Mekan, float | None]]]:
    """(toplam eşleşme, [(mekân, metre cinsinden mesafe)]) döndürür.

    Konum varsa yarıçap içindekiler yakından uzağa, yoksa puanı yüksekten düşüğe sıralanır.
    """
    kosullar: list[ColumnElement[bool]] = []
    if kategori_id is not None:
        kosullar.append(Mekan.kategori_id == kategori_id)
    if butce is not None:
        kosullar.append(Mekan.fiyat_segmenti == butce)
    # Her kelime ad, açıklama, adres veya spesiyallerin birinde geçmeli.
    for kelime in _sadelestir(q or "").split():
        kosullar.append(
            or_(
                *(_iceriyor(s, kelime) for s in (Mekan.mekan_adi, Mekan.aciklama, Mekan.adres)),
                Mekan.mekan_id.in_(select(Spesiyal.mekan_id).where(_iceriyor(Spesiyal.ad, kelime))),
            )
        )

    sorgu = select(Mekan)
    if konum is None:
        sira = (Mekan.ortalama_puan.desc(), Mekan.yorum_sayisi.desc(), Mekan.mekan_id)
    else:
        mesafe = mekan_mesafesi_m(*konum)
        kosullar += [kaba_kutu(*konum, yaricap_km * 1000), mesafe <= yaricap_km * 1000]
        sorgu = sorgu.add_columns(mesafe)
        sira = (mesafe, Mekan.mekan_id)

    toplam = db.scalar(select(func.count()).select_from(Mekan).where(*kosullar)) or 0
    satirlar = db.execute(
        sorgu.where(*kosullar)
        .options(joinedload(Mekan.kategori), selectinload(Mekan.calisma_saatleri))
        .order_by(*sira)
        .limit(limit)
        .offset(offset)
    )
    return toplam, [(s[0], s[1] if konum else None) for s in satirlar]


def mekan_getir(db: Session, mekan_id: int) -> Mekan | None:
    """Mekânı bütün ayrıntılarıyla getirir."""
    return db.get(
        Mekan,
        mekan_id,
        options=[
            joinedload(Mekan.kategori),
            selectinload(Mekan.calisma_saatleri),
            selectinload(Mekan.spesiyaller),
            selectinload(Mekan.ulasim_hatlari),
        ],
    )
