import pytest
from sqlalchemy import select

from app.models import Kategori, Mekan, UlasimHatti
from app.openapi_aktar import DOSYA, sozlesme
from app.seed import seed
from app.services.konum import mesafe_m

MERKEZ = {"enlem": 41.6818, "boylam": 32.2393}
KONAK, BALIK, MUZE, INKUMU, KUAFOR = (
    "Tarihi Konak Kahvaltı Evi",
    "Irmak Kenarı Balık Lokantası",
    "Kent Tarihi Müzesi",
    "İnkumu Sahil Yürüyüş Hattı",
    "Merkez Erkek Kuaförü",
)


@pytest.fixture
def ornek(db):
    seed(db)
    db.expunge_all()


@pytest.fixture
def ara(istemci, ornek):
    def _ara(**parametreler):
        y = istemci.get("/places", params=parametreler)
        assert y.status_code == 200, y.text
        return y.json()

    return _ara


def adlar(yanit):
    return [m["mekan_adi"] for m in yanit["sonuclar"]]


def mekan_id(db, ad):
    return db.scalar(select(Mekan.mekan_id).where(Mekan.mekan_adi == ad))


def mekan_ekle(db, **alanlar):
    m = Mekan(kategori_id=db.scalar(select(Kategori.kategori_id).limit(1)), **alanlar)
    db.add(m)
    db.flush()
    return m


def test_kategoriler(istemci, ornek):
    y = istemci.get("/categories")
    assert y.status_code == 200
    assert [k["kategori_adi"] for k in y.json()] == ["Gastronomi", "Gezi & Kültür", "Kişisel Bakım"]


def test_konumla_arama_yakindan_uzaga_siralar(ara):
    y = ara(**MERKEZ)
    assert adlar(y) == [KONAK, KUAFOR, MUZE, INKUMU, BALIK]
    mesafeler = [m["mesafe_m"] for m in y["sonuclar"]]
    assert mesafeler == sorted(mesafeler) and mesafeler[0] == 0
    ilk = y["sonuclar"][0]
    assert ilk["kategori"]["modul_turu"] == "gastronomi"
    assert len(ilk["calisma_saatleri"]) == 7
    assert "sahip_id" not in ilk


def test_yaricap_disindakiler_gelmez(ara):
    assert adlar(ara(**MERKEZ, yaricap_km=1)) == [KONAK, KUAFOR, MUZE]
    assert ara(enlem=0, boylam=0)["toplam"] == 0


def test_yaricap_siniri(ara, db):
    m = mekan_ekle(db, mekan_adi="Sınır", enlem=10, boylam=10)
    km = mesafe_m(10.03, 10.04, m.enlem, m.boylam) / 1000
    assert ara(enlem=10.03, boylam=10.04, yaricap_km=km + 0.001)["toplam"] == 1
    assert ara(enlem=10.03, boylam=10.04, yaricap_km=km - 0.001)["toplam"] == 0


@pytest.mark.parametrize(
    ("mekan", "aranan"), [((0, 179.99), (0, -179.99)), ((90, 0), (89.99, 120)), ((-90, 5), (-90, 0))]
)
def test_kutup_ve_180_meridyeni(ara, db, mekan, aranan):
    mekan_ekle(db, mekan_adi="Uç", enlem=mekan[0], boylam=mekan[1])
    assert adlar(ara(enlem=aranan[0], boylam=aranan[1], yaricap_km=5)) == ["Uç"]


def test_filtreler(ara, db):
    gezi = db.scalar(select(Kategori.kategori_id).where(Kategori.modul_turu == "gezi_kultur"))
    assert set(adlar(ara(kategori_id=gezi))) == {MUZE, INKUMU}
    assert adlar(ara(butce="3")) == [BALIK]
    assert adlar(ara(kategori_id=gezi, butce="1", q="sahil", **MERKEZ)) == [INKUMU]
    assert ara(kategori_id=gezi, butce="3")["toplam"] == 0


@pytest.mark.parametrize(
    ("q", "beklenen"),
    [
        ("inkumu", {INKUMU}),
        ("İNKUMU", {INKUMU}),
        ("I\u0307nkumu", {INKUMU}),  # ayrık noktalı İ
        ("KAHVALTI", {KONAK}),
        ("kuafor", {KUAFOR}),
        ("müzesi kent", {MUZE}),  # kelime sırası önemsiz
        ("levrek", {BALIK}),  # spesiyal
        ("Cumhuriyet", {KUAFOR}),  # adres
        ("%", set()),
        ("_", set()),
        ("olmayan", set()),
        ("  ", {KONAK, BALIK, MUZE, INKUMU, KUAFOR}),
    ],
)
def test_anahtar_kelime(ara, q, beklenen):
    assert set(adlar(ara(q=q))) == beklenen


def test_konumsuz_arama_puana_gore_siralar(ara, db):
    db.get(Mekan, mekan_id(db, INKUMU)).ortalama_puan = 4.5
    db.flush()
    y = ara()
    assert adlar(y)[0] == INKUMU
    assert y["sonuclar"][0]["ortalama_puan"] == 4.5
    assert y["sonuclar"][0]["mesafe_m"] is None


def test_sayfalama(ara):
    sayfalar = [ara(sayfa=s, sayfa_boyutu=2) for s in (1, 2, 3, 4)]
    assert [len(s["sonuclar"]) for s in sayfalar] == [2, 2, 1, 0]
    assert {s["toplam"] for s in sayfalar} == {5}
    assert len({ad for s in sayfalar for ad in adlar(s)}) == 5


@pytest.mark.parametrize(
    ("parametreler", "kod"),
    [
        ({"enlem": 41}, 400),
        ({"boylam": 32}, 400),
        ({"enlem": 91, "boylam": 32}, 422),
        ({"enlem": "nan", "boylam": 32}, 422),
        (MERKEZ | {"yaricap_km": 0}, 422),
        (MERKEZ | {"yaricap_km": 101}, 422),
        ({"butce": "4"}, 422),
        ({"kategori_id": 2**31}, 422),
        ({"q": "a\x00b"}, 422),
        ({"q": "a" * 101}, 422),
        ({"sayfa": 0}, 422),
        ({"sayfa_boyutu": 101}, 422),
    ],
)
def test_gecersiz_parametre(istemci, parametreler, kod):
    assert istemci.get("/places", params=parametreler).status_code == kod


def test_mekan_detayi(istemci, ornek, db):
    y = istemci.get(f"/places/{mekan_id(db, BALIK)}")
    assert y.status_code == 200, y.text
    m = y.json()
    assert (m["mekan_adi"], m["ortalama_puan"], m["yorum_sayisi"]) == (BALIK, 0, 0)
    assert [s["gun"] for s in m["calisma_saatleri"]] == list(range(1, 8))
    assert m["calisma_saatleri"][0]["kapali_mi"] is True
    assert m["calisma_saatleri"][1]["kapanis"] == "00:30:00"
    assert m["spesiyaller"][0]["fiyat"] == 480.0
    assert m["ulasim_hatlari"][0]["hat_kodu"] == "B2"
    assert "sahip_id" not in m


def test_ulasim(istemci, ornek, db):
    kimlik = mekan_id(db, MUZE)
    y = istemci.get("/transit/route", params={"mekan_id": kimlik})
    assert y.status_code == 200, y.text
    otobus, tren = y.json()["hatlar"]  # durağı yakın olan önce
    assert (otobus["arac_turu"], otobus["hat_kodu"], tren["arac_turu"]) == ("otobus", "B1", "tren")
    assert 40 < otobus["durak_mesafe_m"] < 60 and otobus["yurume_dakika"] == 1
    assert 280 < tren["durak_mesafe_m"] < 320 and tren["yurume_dakika"] == 4
    assert "B1" in tren["aktarma_bilgisi"]
    assert istemci.get(f"/places/{kimlik}").json()["ulasim_hatlari"] == [otobus, tren]

    y = istemci.get("/transit/route", params={"mekan_id": kimlik, "arac_turu": "tren"})
    assert y.json()["hatlar"] == [tren]


def test_ulasim_hatti_olmayan_mekan(istemci, ornek, db):
    m = mekan_ekle(db, mekan_adi="Hatsız", enlem=41, boylam=32)
    y = istemci.get("/transit/route", params={"mekan_id": m.mekan_id})
    assert (y.status_code, y.json()["hatlar"]) == (200, [])
    db.add(
        UlasimHatti(
            mekan_id=m.mekan_id,
            arac_turu="metro",
            hat_kodu="M1",
            durak_adi="Kapı",
            durak_enlem=41,
            durak_boylam=32,
        )
    )
    db.flush()
    db.expunge_all()
    hat = istemci.get("/transit/route", params={"mekan_id": m.mekan_id}).json()["hatlar"][0]
    assert (hat["arac_turu"], hat["durak_mesafe_m"], hat["yurume_dakika"]) == ("metro", 0, 1)


def test_olmayan_mekan_ve_gecersiz_arac(istemci):
    assert istemci.get("/places/999999").status_code == 404
    assert istemci.get("/transit/route", params={"mekan_id": 999999}).status_code == 404
    assert istemci.get("/transit/route").status_code == 422
    y = istemci.get("/transit/route", params={"mekan_id": 1, "arac_turu": "ucak"})
    assert y.status_code == 422


def test_openapi_dosyasi_guncel():
    """Uç noktalar değiştiyse: python -m app.openapi_aktar"""
    assert DOSYA.read_text(encoding="utf-8") == sozlesme()
