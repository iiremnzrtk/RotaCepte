"""Faz 10: Uçtan uca (E2E) performans, KVKK veri silme ve erişim izolasyonu testleri."""

import time
from datetime import UTC, datetime
from types import SimpleNamespace

from fastapi.testclient import TestClient

from app.config import settings
from app.database import get_db
from app.main import app
from app.models import Kategori, Mekan, SeyahatRotasi
from app.schemas.rota import AiProgramSemasi, GunlukProgram, SaatlikDurak
from app.services import hiz_siniri
from app.services.depolama import kullanici_fotograflarini_sil, yorum_fotografi_yukle
from app.yetki import giris_yapan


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
                mekan_adi="Ayasofya",
                aciklama="Tarihi yapı",
                adres="Sultanahmet",
                enlem=41.0086,
                boylam=28.9802,
                fiyat_segmenti="1",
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


def test_faz10_performans_butceleri(monkeypatch):
    """Rota üretimi (<5 sn) ve çevrimdışı paket açılışı (<1 sn) hedeflerini doğrular."""
    hiz_siniri.sifirla()
    sahte_db = _SahteDb()
    ornek_program = AiProgramSemasi(
        rota_basligi="3 Günlük Tarih Rotası",
        ozet="Tarihi yarımada",
        gunler=[
            GunlukProgram(
                gun=1,
                tema="Tarih",
                duraklar=[
                    SaatlikDurak(
                        saat="09:00",
                        mekan_id=1,
                        mekan_adi="Ayasofya",
                        aktivite="Gezi",
                        sure_dakika=90,
                    )
                ],
            )
        ],
    )
    monkeypatch.setattr("app.services.ai_rota.gemini.json_uret", lambda *_a, **_k: ornek_program)
    kullanici = SimpleNamespace(
        kullanici_id=50,
        ad_soyad="QA Turist",
        eposta="qa@example.com",
        tercih_dili="en",
        rol="turist",
    )
    app.dependency_overrides[get_db] = lambda: sahte_db
    app.dependency_overrides[giris_yapan] = lambda: kullanici
    try:
        istemci = TestClient(app)

        t0 = time.perf_counter()
        rota_yaniti = istemci.post(
            "/ai/routes/generate",
            json={"gun_sayisi": 3, "butce": "2", "ilgi_alanlari": ["tarih"], "cevrimdisi_paket": True},
        )
        rota_suresi = time.perf_counter() - t0
        assert rota_yaniti.status_code == 201
        assert rota_suresi < 5.0

        rota_id = rota_yaniti.json()["rota_id"]
        t1 = time.perf_counter()
        paket_yaniti = istemci.get(f"/routes/{rota_id}?download=true")
        paket_suresi = time.perf_counter() - t1
        assert paket_yaniti.status_code == 200
        assert paket_suresi < 1.0
    finally:
        app.dependency_overrides.clear()


def test_faz10_kvkk_foto_temizleme(tmp_path, monkeypatch):
    """KVKK hesap silme akışında kullanıcının depolamadaki fotoğraflarının silindiğini doğrular."""
    monkeypatch.setattr(settings, "storage_dizini", tmp_path)
    png_bayt = b"\x89PNG\r\n\x1a\n" + b"\x00" * 16
    url = yorum_fotografi_yukle(kullanici_id=77, yorum_id=12, veri=png_bayt, mime_tipi="image/png")
    assert "/77/yorum_12.png" in url
    assert (tmp_path / "77" / "yorum_12.png").exists()

    kullanici_fotograflarini_sil(77)
    assert not (tmp_path / "77").exists()
