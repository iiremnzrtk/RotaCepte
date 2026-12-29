"""Geliştirme için örnek veri ekler: python -m app.seed

Mekân, fiyat, saat ve hat bilgileri uydurmadır; gerçek kullanıcıya gösterilmemelidir.
Tekrar çalıştırılabilir: adı zaten kayıtlı olan kategori ve mekânları atlar.
"""

from datetime import time
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import SessionLocal
from app.models import CalismaSaati, Kategori, Mekan, Spesiyal, UlasimHatti

KATEGORILER = [
    ("Gastronomi", "gastronomi", "restaurant"),
    ("Gezi & Kültür", "gezi_kultur", "museum"),
    ("Kişisel Bakım", "kisisel_bakim", "content_cut"),
]


def _saatler(acilis: time, kapanis: time, kapali_gunler: tuple[int, ...] = ()) -> list[CalismaSaati]:
    return [
        CalismaSaati(gun=gun, kapali_mi=True)
        if gun in kapali_gunler
        else CalismaSaati(gun=gun, acilis=acilis, kapanis=kapanis, kapali_mi=False)
        for gun in range(1, 8)
    ]


def _mekanlar() -> list[tuple[str, Mekan]]:
    """(kategori adı, mekân) çiftleri."""
    return [
        (
            "Gastronomi",
            Mekan(
                mekan_adi="Tarihi Konak Kahvaltı Evi",
                aciklama="Konak mimarisinde yöresel serpme kahvaltı.",
                adres="Merkez Mah. Konak Sok. No:12, Bartın",
                enlem=41.6818,
                boylam=32.2393,
                fiyat_segmenti="2",
                calisma_saatleri=_saatler(time(8), time(16)),
                spesiyaller=[
                    Spesiyal(ad="Serpme kahvaltı", aciklama="İki kişilik", fiyat=Decimal("650.00")),
                    Spesiyal(ad="Taş fırın böreği", fiyat=Decimal("120.00")),
                ],
                ulasim_hatlari=[
                    UlasimHatti(
                        arac_turu="otobus",
                        hat_kodu="B1",
                        durak_adi="Konak Durağı",
                        durak_enlem=41.6821,
                        durak_boylam=32.2401,
                        aktarma_bilgisi="Merkez aktarma durağına 2 dakika yürüme mesafesi",
                    )
                ],
            ),
        ),
        (
            "Gastronomi",
            Mekan(
                mekan_adi="Irmak Kenarı Balık Lokantası",
                aciklama="Irmak manzaralı balık lokantası.",
                adres="Yalı Cad. No:7, Bartın",
                enlem=41.6349,
                boylam=32.3375,
                fiyat_segmenti="3",
                # Gece yarısından sonra kapanır.
                calisma_saatleri=_saatler(time(12), time(0, 30), kapali_gunler=(1,)),
                spesiyaller=[Spesiyal(ad="Izgara levrek", fiyat=Decimal("480.00"))],
                ulasim_hatlari=[
                    UlasimHatti(
                        arac_turu="otobus",
                        hat_kodu="B2",
                        durak_adi="Yalı Durağı",
                        durak_enlem=41.6353,
                        durak_boylam=32.3381,
                    )
                ],
            ),
        ),
        (
            "Gezi & Kültür",
            Mekan(
                mekan_adi="Kent Tarihi Müzesi",
                aciklama="Bölge tarihi ve ahşap işçiliği koleksiyonu.",
                adres="Müze Cad. No:4, Bartın",
                enlem=41.6805,
                boylam=32.2410,
                fiyat_segmenti="1",
                calisma_saatleri=_saatler(time(9), time(18), kapali_gunler=(1,)),
                ulasim_hatlari=[
                    UlasimHatti(
                        arac_turu="otobus",
                        hat_kodu="B1",
                        durak_adi="Müze Durağı",
                        durak_enlem=41.6808,
                        durak_boylam=32.2415,
                    ),
                    UlasimHatti(
                        arac_turu="tren",
                        hat_kodu="T1",
                        durak_adi="Gar",
                        durak_enlem=41.6790,
                        durak_boylam=32.2440,
                        aktarma_bilgisi="Gardan B1 otobüsüne aktarma yapılır",
                    ),
                ],
            ),
        ),
        (
            "Gezi & Kültür",
            Mekan(
                mekan_adi="İnkumu Sahil Yürüyüş Hattı",
                aciklama="Gün batımı manzaralı sahil yürüyüşü.",
                adres="İnkumu Sahil Bandı, Bartın",
                enlem=41.7325,
                boylam=32.1980,
                fiyat_segmenti="1",
                calisma_saatleri=_saatler(time(0), time(23, 59)),
                ulasim_hatlari=[
                    UlasimHatti(
                        arac_turu="otobus",
                        hat_kodu="B5",
                        durak_adi="İnkumu Sahil",
                        durak_enlem=41.7319,
                        durak_boylam=32.1988,
                        aktarma_bilgisi="Merkezden B1 ile gelip B5'e aktarma yapılır",
                    )
                ],
            ),
        ),
        (
            "Kişisel Bakım",
            Mekan(
                mekan_adi="Merkez Erkek Kuaförü",
                aciklama="Saç kesimi ve sakal bakımı.",
                adres="Cumhuriyet Cad. No:28, Bartın",
                enlem=41.6822,
                boylam=32.2375,
                fiyat_segmenti="2",
                calisma_saatleri=_saatler(time(9), time(20), kapali_gunler=(7,)),
                spesiyaller=[Spesiyal(ad="Saç ve sakal", fiyat=Decimal("400.00"))],
                ulasim_hatlari=[
                    UlasimHatti(
                        arac_turu="otobus",
                        hat_kodu="B1",
                        durak_adi="Cumhuriyet Durağı",
                        durak_enlem=41.6824,
                        durak_boylam=32.2380,
                    )
                ],
            ),
        ),
    ]


def seed(db: Session) -> tuple[int, int]:
    """Eklenen (kategori, mekân) sayısını döndürür. Commit çağırana aittir."""
    kategoriler = {k.kategori_adi: k for k in db.scalars(select(Kategori))}
    yeni_kategori = 0
    for ad, modul, ikon in KATEGORILER:
        if ad not in kategoriler:
            kategoriler[ad] = Kategori(kategori_adi=ad, modul_turu=modul, ikon_kodu=ikon)
            db.add(kategoriler[ad])
            yeni_kategori += 1
    db.flush()

    mevcut = set(db.scalars(select(Mekan.mekan_adi)))
    yeni_mekan = 0
    for kategori_adi, mekan in _mekanlar():
        if mekan.mekan_adi not in mevcut:
            mekan.kategori_id = kategoriler[kategori_adi].kategori_id
            db.add(mekan)
            yeni_mekan += 1
    db.flush()
    return yeni_kategori, yeni_mekan


if __name__ == "__main__":
    with SessionLocal.begin() as oturum:
        k, m = seed(oturum)
    print(f"{k} kategori, {m} mekan eklendi.")
