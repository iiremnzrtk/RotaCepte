"""Faz 5 (AI rota üretimi, çevrimdışı paket, sesli rehber önbelleği, STT) testleri."""

from datetime import UTC, datetime
from types import SimpleNamespace

from fastapi.testclient import TestClient

from app.config import settings
from app.database import get_db
from app.main import app
from app.models import Kategori, Kullanici, Mekan, SeyahatRotasi
from app.schemas.rota import AiProgramSemasi, GunlukProgram, SaatlikDurak
from app.services import hiz_siniri
from app.services.gemini import _semayi_duzlestir
from app.services.sesli_rehber import _pcm_wav_paketle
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
                kategori=Kategori(kategori_adi="Gezi", modul_turu="gezi_kultur"),
            )
        }
        self._sonraki_rota_id = 1

    def scalars(self, _sorgu):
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


def _ornek_program() -> AiProgramSemasi:
    return AiProgramSemasi(
        rota_basligi="2 Günlük Kültür Rotası",
        ozet="Tarihi duraklar",
        gunler=[
            GunlukProgram(
                gun=1,
                tema="Tarihi Yarımada",
                duraklar=[
                    SaatlikDurak(
                        saat="09:00",
                        mekan_id=1,
                        mekan_adi="Topkapı Sarayı",
                        aktivite="Saray gezisi",
                        sure_dakika=120,
                    )
                ],
            ),
            GunlukProgram(
                gun=2,
                tema="Boğaz Hattı",
                duraklar=[
                    SaatlikDurak(
                        saat="10:00",
                        mekan_id=1,
                        mekan_adi="Topkapı Sarayı",
                        aktivite="Bahçe turu",
                        sure_dakika=90,
                    )
                ],
            ),
        ],
    )


def test_sema_defs_ve_ref_temizlenir():
    duz = _semayi_duzlestir(AiProgramSemasi.model_json_schema())
    metin = str(duz)
    assert "$defs" not in metin
    assert "$ref" not in metin


def test_faz5_rota_uret_listele_paket_ve_yetki(monkeypatch):
    hiz_siniri.sifirla()
    sahte_db = _SahteDb()
    aktif_kullanici = _sahte_kullanici(10)
    monkeypatch.setattr("app.services.ai_rota.gemini.json_uret", lambda *_a, **_k: _ornek_program())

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


def test_faz5_sesli_rehber_onbellek_dil_dogrulama_ve_stt(tmp_path, monkeypatch):
    hiz_siniri.sifirla()
    sahte_db = _SahteDb()
    aktif_kullanici = _sahte_kullanici(10)
    monkeypatch.setattr(settings, "ses_rehber_dizini", tmp_path)
    monkeypatch.setattr(
        "app.services.sesli_rehber._rehber_metni_uret",
        lambda m, d: f"{m.mekan_adi} sesli rehber metni ({d}).",
    )
    monkeypatch.setattr(
        "app.services.sesli_rehber._tts_wav_uret",
        lambda _metin: _pcm_wav_paketle(b"\x10\x00" * 1600),
    )

    class _SahteModels:
        @staticmethod
        def generate_content(**_kwargs):
            return SimpleNamespace(text="Topkapı Sarayı kaçta açılıyor?")

    monkeypatch.setattr(
        "app.services.sesli_rehber.gemini._istemci",
        lambda: SimpleNamespace(models=_SahteModels()),
    )

    app.dependency_overrides[get_db] = lambda: sahte_db
    app.dependency_overrides[opsiyonel_kullanici] = lambda: None
    app.dependency_overrides[giris_yapan] = lambda: aktif_kullanici
    try:
        istemci = TestClient(app)

        # Uydurma dil kodu reddedilmeli.
        gecersiz_dil = istemci.get("/places/1/audio-guide?lang=xx")
        assert gecersiz_dil.status_code == 422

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
        assert stt.json()["metin"] == "Topkapı Sarayı kaçta açılıyor?"
    finally:
        app.dependency_overrides.clear()
