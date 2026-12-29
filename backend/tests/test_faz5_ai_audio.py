"""Faz 5 (AI rota üretimi, çevrimdışı paket, sesli rehber önbelleği, STT) testleri."""

from datetime import UTC, datetime
from types import SimpleNamespace

from fastapi.testclient import TestClient

from app.config import settings
from app.database import get_db
from app.main import app
from app.models import Kullanici, Mekan, SeyahatRotasi
from app.yetki import giris_yapan, opsiyonel_kullanici


class _SahteSonuc:
    def __init__(self, ogeler):
        self._ogeler = ogeler

    def all(self):
        return list(self._ogeler)


class _SahteDb:
    def __init__(self):
        self.rotalar: dict[int, SeyahatRotasi] = {}
        self.mekanlar: dict[int, Mekan] = {
            1: Mekan(
                mekan_id=1,
                kategori_id=1,
                sahip_id=None,
                mekan_adi="Topkapı Sarayı",
                aciklama="Osmanlı padişahlarının yaşadığı tarihi saray.",
                adres="Cankurtaran, Fatih",
                enlem=41.0115,
                boylam=28.9834,
                fiyat_segmenti="2",
            )
        }
        self._sonraki_rota_id = 1

    def scalars(self, _sorgu):
        # Basit testlerde mekân veya rota listesi döndürür.
        metin = str(_sorgu)
        if "seyahat_rotalari" in metin:
            return _SahteSonuc(self.rotalar.values())
        return _SahteSonuc(self.mekanlar.values())

    def get(self, model, kayit_id):
        if model is SeyahatRotasi:
            return self.rotalar.get(kayit_id)
        if model is Mekan:
            return self.mekanlar.get(kayit_id)
        return None

    def add(self, nesne):
        if isinstance(nesne, SeyahatRotasi):
            nesne.rota_id = self._sonraki_rota_id
            self._sonraki_rota_id += 1
            nesne.olusturma_tarihi = datetime.now(UTC)
            self.rotalar[nesne.rota_id] = nesne

    def commit(self):
        return None

    def refresh(self, _nesne):
        return None


def _sahte_kullanici(kullanici_id: int = 10) -> Kullanici:
    return SimpleNamespace(
        kullanici_id=kullanici_id,
        ad_soyad="İrem Test",
        eposta=f"irem{kullanici_id}@example.com",
        tercih_dili="tr",
        rol="turist",
    )


def test_faz5_rota_uret_listele_paket_ve_yetki():
    sahte_db = _SahteDb()
    aktif_kullanici = _sahte_kullanici(10)

    app.dependency_overrides[get_db] = lambda: sahte_db
    app.dependency_overrides[giris_yapan] = lambda: aktif_kullanici
    try:
        istemci = TestClient(app)
        uretim = istemci.post(
            "/ai/routes/generate",
            json={
                "gun_sayisi": 2,
                "butce": "2",
                "ilgi_alanlari": ["tarih", "kültür"],
                "cevrimdisi_paket": True,
            },
        )
        assert uretim.status_code == 201
        veri = uretim.json()
        assert veri["gun_sayisi"] == 2
        assert len(veri["ai_program_json"]["gunler"]) == 2

        liste = istemci.get("/routes")
        assert liste.status_code == 200
        assert len(liste.json()) == 1

        paket = istemci.get(f"/routes/{veri['rota_id']}?download=true")
        assert paket.status_code == 200
        assert "attachment;" in paket.headers["content-disposition"]
        assert paket.json()["rota"]["rota_id"] == veri["rota_id"]
        assert len(paket.json()["mekanlar"]) == 1

        # Başka bir kullanıcı başkasının rotasını açamamalı.
        aktif_kullanici = _sahte_kullanici(99)
        app.dependency_overrides[giris_yapan] = lambda: aktif_kullanici
        yasak = istemci.get(f"/routes/{veri['rota_id']}")
        assert yasak.status_code == 403
    finally:
        app.dependency_overrides.clear()


def test_faz5_sesli_rehber_onbellek_ve_stt(tmp_path, monkeypatch):
    sahte_db = _SahteDb()
    aktif_kullanici = _sahte_kullanici(10)
    monkeypatch.setattr(settings, "ses_rehber_dizini", tmp_path)

    app.dependency_overrides[get_db] = lambda: sahte_db
    app.dependency_overrides[opsiyonel_kullanici] = lambda: None
    app.dependency_overrides[giris_yapan] = lambda: aktif_kullanici
    try:
        istemci = TestClient(app)
        ilk = istemci.get("/places/1/audio-guide?lang=tr")
        assert ilk.status_code == 200
        assert ilk.json()["onbellekten"] is False

        ikinci = istemci.get("/places/1/audio-guide?lang=tr")
        assert ikinci.status_code == 200
        assert ikinci.json()["onbellekten"] is True
        assert ikinci.json()["metin"] == ilk.json()["metin"]

        dosya = istemci.get("/places/1/audio-guide/file?lang=tr")
        assert dosya.status_code == 200
        assert dosya.headers["content-type"].startswith("audio/wav")

        stt = istemci.post(
            "/ai/stt",
            files={"audio": ("soru.wav", b"RIFF0000WAVEfmt ", "audio/wav")},
            data={"lang": "tr"},
        )
        assert stt.status_code == 200
        assert stt.json()["dil"] == "tr"
        assert stt.json()["metin"]
    finally:
        app.dependency_overrides.clear()
