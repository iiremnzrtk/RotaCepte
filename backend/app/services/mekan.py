import re
import unicodedata
from collections.abc import Sequence
from typing import NamedTuple

from sqlalchemy import ColumnElement, case, func, literal, or_, select
from sqlalchemy.orm import InstrumentedAttribute, Session, joinedload, selectinload

from app.models import Kategori, Mekan, Spesiyal, UlasimHatti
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


_AYRINTILAR = (
    joinedload(Mekan.kategori),
    selectinload(Mekan.calisma_saatleri),
    selectinload(Mekan.spesiyaller),
    selectinload(Mekan.ulasim_hatlari),
)


def mekan_getir(db: Session, mekan_id: int) -> Mekan | None:
    """Mekânı bütün ayrıntılarıyla getirir."""
    return db.get(Mekan, mekan_id, options=_AYRINTILAR)


def mekanlari_getir(db: Session, mekan_idler: Sequence[int]) -> list[Mekan]:
    """Mekânları bütün ayrıntılarıyla, verilen sırada getirir."""
    bulunan = {
        m.mekan_id: m
        for m in db.scalars(
            select(Mekan).where(Mekan.mekan_id.in_(mekan_idler)).options(*_AYRINTILAR)
        )
    }
    return [bulunan[i] for i in mekan_idler if i in bulunan]


# Sorularda sık geçen, mekân ayırt etmeyen sözcükler (sadeleştirilmiş).
_ETKISIZ = frozenset(
    "acaba ama bana ben beni bir biraz bize cok daha ile icin icinde istiyorum kac kadar misin "
    "musun nasil nedir nerede nereye neresi oraya orada orasi olan olarak saat sana sehir sonra "
    "simdi var veya yakin yakinda yakinimda yok and any are can for from how near nearby the there "
    "this what when where which with you".split()
)


def kelimeyle_bul(
    db: Session, metin: str, *, konum: Konum | None = None, limit: int = 8
) -> list[int]:
    """Serbest metindeki sözcüklerle eşleşen mekânların id'leri, en ilgiliden başlayarak.

    mekan_ara'dan farkı: sözcüklerin hepsi değil herhangi biri yeter, Türkçe ekler gevşek
    eşleşir ("müzeye" ile "Müzesi"), duraklar ve hat kodları da aranır.
    """
    kelimeler = dict.fromkeys(re.findall(r"[^\W_]+", _sadelestir(metin)))
    puanlar = []
    for kelime in [k for k in kelimeler if len(k) > 1 and k not in _ETKISIZ][:12]:
        hat = func.lower(UlasimHatti.hat_kodu) == kelime
        kosullar = []
        if len(kelime) > 2:
            kok = kelime[: max(4, len(kelime) - 3)]
            puanlar.append(case((_iceriyor(Mekan.mekan_adi, kok), 3), else_=0))
            # Kök kısaltılınca "İzmit" ile "İzmir" aynı görünür; tam yazılan yer öne geçer.
            puanlar.append(case((_iceriyor(Mekan.adres, kelime), 4), else_=0))
            hat = or_(hat, _iceriyor(UlasimHatti.durak_adi, kok), literal(kelime).startswith(UlasimHatti.arac_turu))
            kosullar = [
                _iceriyor(Mekan.aciklama, kok),
                _iceriyor(Mekan.adres, kok),
                Mekan.mekan_id.in_(select(Spesiyal.mekan_id).where(_iceriyor(Spesiyal.ad, kok))),
            ]
        kosullar.append(Mekan.mekan_id.in_(select(UlasimHatti.mekan_id).where(hat)))
        puanlar.append(case((or_(*kosullar), 1), else_=0))
    if not puanlar:
        return []
    puan = sum(puanlar[1:], puanlar[0])
    yakinlik = mekan_mesafesi_m(*konum) if konum else Mekan.ortalama_puan.desc()
    return list(
        db.scalars(
            select(Mekan.mekan_id)
            .where(puan > 0)
            .order_by(puan.desc(), yakinlik, Mekan.mekan_id)
            .limit(limit)
        )
    )
