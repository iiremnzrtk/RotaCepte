"""Gerçek Gemini SDK'sı, yerel sahte bir Gemini sunucusuna karşı çalıştırılır."""

import json
import threading
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import pytest
from google import genai
from pydantic import SecretStr
from sqlalchemy import select

from app.models import CalismaSaati, Kullanici, Mekan
from app.seed import seed
from app.services import gemini, hiz_siniri
from app.services.asistan import TURKIYE, CeviriCiktisi, acik_mi, baglam_getir
from app.services.gemini import Ileti
from app.services.guvenlik import token_uret
from app.services.mekan import Konum, kelimeyle_bul

MERKEZ = {"enlem": 41.6818, "boylam": 32.2393}
KONAK, BALIK, MUZE, INKUMU, KUAFOR = (
    "Tarihi Konak Kahvaltı Evi",
    "Irmak Kenarı Balık Lokantası",
    "Kent Tarihi Müzesi",
    "İnkumu Sahil Yürüyüş Hattı",
    "Merkez Erkek Kuaförü",
)


@pytest.fixture(autouse=True)
def _temiz_sayac():
    hiz_siniri.sifirla()


@pytest.fixture
def ornek(db):
    seed(db)
    db.expunge_all()


@pytest.fixture
def kullanici(db):
    k = Kullanici(
        ad_soyad="Gizli Ad",
        eposta="gizli@example.com",
        sifre_hash="x",
        tercih_dili="de",
        kvkk_onay_tarihi=datetime.now(TURKIYE),
    )
    db.add(k)
    db.commit()
    return k


@pytest.fixture
def baslik(kullanici):
    return {"Authorization": f"Bearer {token_uret(kullanici.kullanici_id)}"}


class SahteGemini:
    def __init__(self):
        self.istekler = []
        self.cikti = {}
        self.kodlar = []  # sıradaki yanıtların HTTP kodları, bitince 200
        self.durum = "completed"
        self.dur = threading.Event()
        self.beklet = 0  # yanıtı geciktirilecek ilk istek sayısı


@pytest.fixture
def sahte(monkeypatch):
    s = SahteGemini()

    class Isleyici(BaseHTTPRequestHandler):
        def do_POST(self):
            s.istekler.append(json.loads(self.rfile.read(int(self.headers["Content-Length"]))))
            if len(s.istekler) <= s.beklet:
                s.dur.wait(5)
            kod = s.kodlar.pop(0) if s.kodlar else 200
            metin = s.cikti if isinstance(s.cikti, str) else json.dumps(s.cikti)
            adim = {"type": "model_output", "content": [{"type": "text", "text": metin}]}
            govde = {"id": "1", "status": s.durum, "steps": [adim]}
            if kod != 200:
                govde = {"error": {"code": kod, "message": "gizli ayrıntı", "status": "X"}}
            veri = json.dumps(govde).encode()
            try:
                self.send_response(kod)
                self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", str(len(veri)))
                self.end_headers()
                self.wfile.write(veri)
            except OSError:
                pass  # istemci zaman aşımıyla ayrıldı

        def log_message(self, *_):
            pass

    sunucu = ThreadingHTTPServer(("127.0.0.1", 0), Isleyici)
    threading.Thread(target=sunucu.serve_forever, kwargs={"poll_interval": 0.01}).start()

    # Üretimdeki istemci ayarları kullanılır, yalnızca adres değişir.
    asil = genai.Client

    def istemci(*, api_key, http_options):
        http_options.base_url = f"http://127.0.0.1:{sunucu.server_port}"
        return asil(api_key=api_key, http_options=http_options)

    monkeypatch.setattr(gemini.genai, "Client", istemci)
    monkeypatch.setattr(gemini.settings, "gemini_api_key", SecretStr("test"))
    gemini._istemci_olustur.cache_clear()
    yield s
    s.dur.set()
    gemini._istemci_olustur.cache_clear()
    sunucu.shutdown()
    sunucu.server_close()


def kimlik(db, ad):
    return db.scalar(select(Mekan.mekan_id).where(Mekan.mekan_adi == ad))


def adlar(db, idler):
    return [db.get(Mekan, i).mekan_adi for i in idler]


def gonderilen_kayitlar(istek):
    metin = istek["input"][-1]["content"][0]["text"]
    return json.loads(metin.split("KAYITLAR (JSON):\n")[1].split("\n\nŞu an:")[0])


# --- Bağlam (RAG) ---


@pytest.mark.parametrize(
    ("soru", "ilk"),
    [
        ("Müzeye nasıl giderim?", MUZE),
        ("inkumuda ne yapılır", INKUMU),
        ("Kahvaltı yapabileceğim bir yer var mı?", KONAK),
        ("levrek yemek istiyorum", BALIK),
        ("B5 otobüsü nereye gider?", INKUMU),
        ("trenle gidebileceğim yer", MUZE),
        ("Erkek kuaförü arıyorum", KUAFOR),
    ],
)
def test_soru_dogru_mekani_bulur(db, ornek, soru, ilk):
    assert adlar(db, kelimeyle_bul(db, soru))[0] == ilk


@pytest.mark.parametrize("soru", ["", "?!", "nerede nasıl", "%", "_", "a\x00", "xyzxyz"])
def test_eslesmeyen_soru(db, ornek, soru):
    assert kelimeyle_bul(db, soru) == []


def test_yabanci_dilde_soruda_her_kategori_baglamda(db, ornek):
    baglam = baglam_getir(db, "Is there a museum?", konum=Konum(**MERKEZ))
    assert {m.mekan_adi for m, _ in baglam} == {KONAK, BALIK, MUZE, INKUMU, KUAFOR}
    assert all(u is not None for _, u in baglam)


def test_uzaktaki_kullaniciya_alakasiz_mekan_gelmez(db, ornek):
    uzak = Konum(0, 0)
    assert baglam_getir(db, "something nice", konum=uzak) == []
    assert [m.mekan_adi for m, _ in baglam_getir(db, "İnkumu", konum=uzak)] == [INKUMU]


def test_onceki_iletideki_mekan_baglama_girer(db, ornek):
    gecmis = [Ileti("asistan", f"{INKUMU} güzeldir.")]
    baglam = baglam_getir(db, "Oraya nasıl giderim?", gecmis, Konum(0, 0))
    assert [m.mekan_adi for m, _ in baglam] == [INKUMU]


def test_acik_mi():
    saatler = [
        CalismaSaati(gun=1, kapali_mi=True),
        CalismaSaati(gun=2, acilis=time(12), kapanis=time(0, 30), kapali_mi=False),
        CalismaSaati(gun=3, acilis=time(9), kapanis=time(18), kapali_mi=False),
        CalismaSaati(gun=7, acilis=time(20), kapanis=time(2), kapali_mi=False),
    ]

    def an(gun, *saat):  # 4 Ocak 2027 Pazartesi
        return datetime(2027, 1, 3 + gun, *saat, tzinfo=TURKIYE)

    assert acik_mi(saatler, an(1, 1)) is True  # Pazar gecesinden sarkan
    assert acik_mi(saatler, an(1, 2)) is False
    assert acik_mi(saatler, an(2, 11, 59)) is False
    assert acik_mi(saatler, an(2, 23)) is True
    assert acik_mi(saatler, an(3, 0, 29)) is True
    assert acik_mi(saatler, an(3, 0, 30)) is False
    assert acik_mi(saatler, an(3, 9)) is True
    assert acik_mi(saatler, an(3, 18)) is False
    assert acik_mi(saatler, an(4, 12)) is False
    assert acik_mi([], an(1, 12)) is None


# --- POST /ai/chat ---


def test_sohbet(istemci, ornek, db, baslik, sahte):
    muze, konak = kimlik(db, MUZE), kimlik(db, KONAK)
    sahte.cikti = {"yanit": "Müze B1 ile.", "mekan_idler": [muze, 999999, konak, muze]}
    y = istemci.post(
        "/ai/chat",
        headers=baslik,
        json=MERKEZ
        | {
            "mesaj": "Müzeye nasıl giderim?",
            "gecmis": [
                {"rol": "kullanici", "metin": "Merhaba"},
                {"rol": "asistan", "metin": "Hoş geldin"},
            ],
        },
    )
    assert y.status_code == 200, y.text
    y = y.json()
    assert (y["yanit"], y["dil"]) == ("Müze B1 ile.", "de")
    # Uydurma id atılır, tekrar silinir, sıra korunur.
    assert [k["mekan_id"] for k in y["kaynaklar"]] == [muze, konak]
    assert y["kaynaklar"][0]["mesafe_m"] > 0

    (istek,) = sahte.istekler
    assert istek["store"] is False
    assert istek["model"] == "test-modeli"
    assert istek["generation_config"]["thinking_level"] == "minimal"
    assert "(ISO 639-1): de" in istek["system_instruction"]
    assert [a["type"] for a in istek["input"]] == ["user_input", "model_output", "user_input"]
    kayit = gonderilen_kayitlar(istek)[0]
    assert (kayit["id"], kayit["ad"], kayit["puan"]) == (muze, MUZE, None)
    assert kayit["ulasim"][0]["hat"] == "B1"
    assert kayit["saatler"]["Pazartesi"] == "kapalı"


def test_kisisel_veri_geminiye_gitmez(istemci, ornek, baslik, sahte):
    sahte.cikti = {"yanit": "Merhaba", "mekan_idler": []}
    konum = {"enlem": 41.68123, "boylam": 32.23987}
    y = istemci.post("/ai/chat", headers=baslik, json={"mesaj": "selam", **konum})
    assert y.status_code == 200
    giden = json.dumps(sahte.istekler, ensure_ascii=False)
    for gizli in ("Gizli Ad", "gizli@example.com", "41.68", "32.23"):
        assert gizli not in giden


def test_sohbet_dili_istekle_degisir(istemci, ornek, baslik, sahte):
    sahte.cikti = {"yanit": "Hi", "mekan_idler": []}
    y = istemci.post("/ai/chat", headers=baslik, json={"mesaj": "hi", "dil": "en"})
    assert (y.json()["dil"], y.json()["kaynaklar"]) == ("en", [])
    assert "mesafe_km" not in gonderilen_kayitlar(sahte.istekler[0])[0]


@pytest.mark.parametrize(
    "govde",
    [
        {},
        {"mesaj": "  "},
        {"mesaj": "a" * 1001},
        {"mesaj": "a", "enlem": 41},
        {"mesaj": "a", "enlem": 91, "boylam": 0},
        {"mesaj": "a", "dil": "türkçe"},
        {"mesaj": "a", "gecmis": [{"rol": "sistem", "metin": "x"}]},
        {"mesaj": "a", "gecmis": [{"rol": "asistan", "metin": "x"}] * 11},
        {"mesaj": "\ud800"},
    ],
)
def test_gecersiz_sohbet_istegi(istemci, baslik, sahte, govde):
    y = istemci.post("/ai/chat", headers=baslik, content=json.dumps(govde))
    assert y.status_code == 422
    assert sahte.istekler == []


# --- POST /ai/translate ---


def test_ceviri(istemci, baslik, sahte):
    sahte.cikti = {"ceviri": "Wo ist das Museum?", "kaynak_dil": "tr"}
    y = istemci.post("/ai/translate", headers=baslik, json={"metin": "müze nerede"})
    assert y.status_code == 200, y.text
    assert y.json() == {"ceviri": "Wo ist das Museum?", "kaynak_dil": "tr", "hedef_dil": "de"}

    istek = {"metin": "müze", "hedef_dil": "en", "kaynak_dil": "az"}
    y = istemci.post("/ai/translate", headers=baslik, json=istek).json()
    assert (y["hedef_dil"], y["kaynak_dil"]) == ("en", "az")
    assert "(ISO 639-1): en" in sahte.istekler[1]["system_instruction"]


# --- Yetki, sınır ve hatalar ---


@pytest.mark.parametrize("yol", ["/ai/chat", "/ai/translate"])
def test_misafir_kullanamaz(istemci, sahte, yol):
    assert istemci.post(yol, json={"mesaj": "a", "metin": "a"}).status_code == 401
    assert sahte.istekler == []


def test_hiz_siniri(istemci, baslik, sahte, monkeypatch, db):
    sahte.cikti = {"ceviri": "x", "kaynak_dil": "tr"}
    monkeypatch.setattr(hiz_siniri.settings, "ai_dakika_siniri", 2)
    saat = [1000.0]
    monkeypatch.setattr(hiz_siniri.time, "monotonic", lambda: saat[0])

    def istek(b=baslik):
        return istemci.post("/ai/translate", headers=b, json={"metin": "a"})

    assert istek().status_code == 200
    saat[0] += 20
    assert istek().status_code == 200
    y = istek()
    assert (y.status_code, y.headers["Retry-After"]) == (429, "40")
    assert len(sahte.istekler) == 2

    baska = Kullanici(
        ad_soyad="B", eposta="b@x.com", sifre_hash="x", kvkk_onay_tarihi=datetime.now(TURKIYE)
    )
    db.add(baska)
    db.commit()
    assert istek({"Authorization": f"Bearer {token_uret(baska.kullanici_id)}"}).status_code == 200

    saat[0] += 40
    assert istek().status_code == 200


@pytest.mark.parametrize(
    ("kodlar", "beklenen", "istek_sayisi"),
    [
        ([503], 200, 2),  # geçici hatada bir kez yeniden denenir
        ([503, 503], 502, 2),
        ([429], 503, 1),
        ([400], 502, 1),
    ],
)
def test_gemini_hatalari(istemci, baslik, sahte, kodlar, beklenen, istek_sayisi):
    sahte.cikti = {"ceviri": "x", "kaynak_dil": "tr"}
    sahte.kodlar = list(kodlar)
    y = istemci.post("/ai/translate", headers=baslik, json={"metin": "a"})
    assert (y.status_code, len(sahte.istekler)) == (beklenen, istek_sayisi)
    assert "gizli" not in y.text
    assert ("Retry-After" in y.headers) == (beklenen == 503)


@pytest.mark.parametrize("cikti", ["", "{", "{}", '{"ceviri": "", "kaynak_dil": "tr"}'])
def test_bozuk_yanit(istemci, baslik, sahte, cikti):
    sahte.cikti = cikti
    y = istemci.post("/ai/translate", headers=baslik, json={"metin": "a"})
    assert y.status_code == 502


def test_yarim_kalan_yanit(istemci, baslik, sahte):
    sahte.cikti = {"ceviri": "x", "kaynak_dil": "tr"}
    sahte.durum = "incomplete"
    y = istemci.post("/ai/translate", headers=baslik, json={"metin": "a"})
    assert y.status_code == 502


def _uret(**ayar):
    return gemini.json_uret(
        CeviriCiktisi, talimat="t", iletiler=[Ileti("kullanici", "a")], **ayar
    )


@pytest.mark.parametrize("yedek_sn", [None, 0.1])
def test_zaman_asimi(sahte, yedek_sn):
    sahte.beklet = 2
    with pytest.raises(gemini.AIHatasi) as h:
        _uret(zaman_asimi_sn=0.4, yedek_sn=yedek_sn)
    assert h.value.kod == 504
    assert len(sahte.istekler) == (1 if yedek_sn is None else 2)


def test_yavas_istegin_yedegi_kullanilir(sahte):
    sahte.cikti = {"ceviri": "x", "kaynak_dil": "tr"}
    sahte.beklet = 1
    assert _uret(zaman_asimi_sn=4, yedek_sn=0.1).ceviri == "x"
    assert len(sahte.istekler) == 2 and not sahte.dur.is_set()


def test_yedek_hata_verirse_ilk_istek_beklenir(sahte):
    sahte.cikti = {"ceviri": "x", "kaynak_dil": "tr"}
    sahte.beklet = 1
    sahte.kodlar = [429]  # kod, yanıt sırasında alınır: yedek istek 429 görür
    threading.Timer(0.6, sahte.dur.set).start()
    assert _uret(zaman_asimi_sn=4, yedek_sn=0.1).ceviri == "x"


def test_es_zamanli_ilk_istekler(sahte):
    """İlk istekler aynı anda gelince tek istemci açılmalı."""
    sahte.cikti = {"ceviri": "x", "kaynak_dil": "tr"}
    with ThreadPoolExecutor(8) as havuz:
        assert [s.ceviri for s in havuz.map(lambda _: _uret(), range(8))] == ["x"] * 8
    assert gemini._istemci_olustur.cache_info().misses == 1


def test_anahtar_yoksa_503(istemci, baslik):
    gemini._istemci_olustur.cache_clear()
    y = istemci.post("/ai/translate", headers=baslik, json={"metin": "a"})
    assert y.status_code == 503
    assert "yapılandırılmamış" in y.json()["detail"]
