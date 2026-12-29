"""Faz 9 (yorum/puan, fotoğraf yükleme, raporlama, işletme ve admin uç noktaları) testleri."""

from datetime import UTC, datetime
from decimal import Decimal
from types import SimpleNamespace

from fastapi.testclient import TestClient

from app.config import settings
from app.database import get_db
from app.main import app
from app.models import (
    CalismaSaati,
    Kategori,
    Kullanici,
    Mekan,
    Spesiyal,
    UlasimHatti,
    YorumPuan,
    YorumRaporu,
)
from app.yetki import giris_yapan


class _SahteSonuc:
    def __init__(self, ogeler):
        self._ogeler = ogeler

    def all(self):
        return list(self._ogeler)


class _SahteDb:
    def __init__(self):
        self.kategoriler = {
            1: Kategori(
                kategori_id=1,
                kategori_adi="Tarihi",
                modul_turu="gezi",
                ikon_kodu="landmark",
            )
        }
        self.mekanlar = {
            1: Mekan(
                mekan_id=1,
                kategori_id=1,
                sahip_id=20,
                mekan_adi="Galata Kulesi",
                aciklama="Tarihi kule",
                adres="Beyoğlu",
                enlem=41.0256,
                boylam=28.9744,
                fiyat_segmenti="2",
                ortalama_puan=Decimal("0.0"),
                yorum_sayisi=0,
            )
        }
        self.yorumlar: dict[int, YorumPuan] = {}
        self.raporlar: dict[int, YorumRaporu] = {}
        self.saatler: list[CalismaSaati] = []
        self.spesiyaller: list[Spesiyal] = []
        self.hatlar: dict[int, UlasimHatti] = {}
        self._sayac = {"yorum": 1, "rapor": 1, "mekan": 2, "hat": 1, "saat": 1, "spesiyal": 1}

    def get(self, model, kayit_id):
        harita = {
            Kategori: self.kategoriler,
            Mekan: self.mekanlar,
            YorumPuan: self.yorumlar,
            YorumRaporu: self.raporlar,
            UlasimHatti: self.hatlar,
        }
        return harita.get(model, {}).get(kayit_id)

    def scalar(self, _sorgu):
        return sum(1 for y in self.yorumlar.values() if y.durum == "yayinda")

    def scalars(self, sorgu):
        metin = str(sorgu)
        if "yorum_puanlar" in metin:
            return _SahteSonuc(y for y in self.yorumlar.values() if y.durum == "yayinda")
        if "yorum_raporlari" in metin:
            return _SahteSonuc(self.raporlar.values())
        if "calisma_saatleri" in metin:
            return _SahteSonuc(self.saatler)
        if "spesiyaller" in metin:
            return _SahteSonuc(self.spesiyaller)
        return _SahteSonuc([])

    def add(self, nesne):
        if isinstance(nesne, YorumPuan):
            nesne.yorum_id = self._sayac["yorum"]
            self._sayac["yorum"] += 1
            nesne.durum = nesne.durum or "yayinda"
            nesne.tarih = datetime.now(UTC)
            self.yorumlar[nesne.yorum_id] = nesne
        elif isinstance(nesne, YorumRaporu):
            nesne.rapor_id = self._sayac["rapor"]
            self._sayac["rapor"] += 1
            nesne.durum = nesne.durum or "beklemede"
            nesne.tarih = datetime.now(UTC)
            self.raporlar[nesne.rapor_id] = nesne
        elif isinstance(nesne, Mekan):
            nesne.mekan_id = self._sayac["mekan"]
            self._sayac["mekan"] += 1
            nesne.ortalama_puan = Decimal("0.0")
            nesne.yorum_sayisi = 0
            self.mekanlar[nesne.mekan_id] = nesne
        elif isinstance(nesne, UlasimHatti):
            nesne.hat_id = self._sayac["hat"]
            self._sayac["hat"] += 1
            self.hatlar[nesne.hat_id] = nesne

    def add_all(self, nesneler):
        for n in nesneler:
            if isinstance(n, CalismaSaati):
                n.saat_id = self._sayac["saat"]
                self._sayac["saat"] += 1
                self.saatler.append(n)
            elif isinstance(n, Spesiyal):
                n.spesiyal_id = self._sayac["spesiyal"]
                self._sayac["spesiyal"] += 1
                self.spesiyaller.append(n)

    def delete(self, nesne):
        if isinstance(nesne, YorumPuan):
            self.yorumlar.pop(nesne.yorum_id, None)
        elif isinstance(nesne, Mekan):
            self.mekanlar.pop(nesne.mekan_id, None)
        elif isinstance(nesne, UlasimHatti):
            self.hatlar.pop(nesne.hat_id, None)

    def execute(self, _sorgu):
        metin = str(_sorgu)
        if "DELETE FROM calisma_saatleri" in metin:
            self.saatler.clear()
        elif "DELETE FROM spesiyaller" in metin:
            self.spesiyaller.clear()
        elif "UPDATE yorum_raporlari" in metin:
            for r in self.raporlar.values():
                if r.durum == "beklemede":
                    r.durum = "incelendi"

    def flush(self):
        return None

    def commit(self):
        return None

    def refresh(self, _nesne):
        return None


def _kullanici(kullanici_id: int, rol: str) -> Kullanici:
    return SimpleNamespace(
        kullanici_id=kullanici_id,
        ad_soyad=f"Kullanıcı {kullanici_id}",
        eposta=f"k{kullanici_id}@example.com",
        tercih_dili="tr",
        rol=rol,
    )


def test_faz9_yorum_foto_rapor_ve_puan_yenileme(tmp_path, monkeypatch):
    sahte_db = _SahteDb()
    turist = _kullanici(10, "turist")
    monkeypatch.setattr(settings, "storage_dizini", tmp_path)
    monkeypatch.setattr("app.routers.reviews.puanlari_yenile", lambda _db, _ids: None)

    app.dependency_overrides[get_db] = lambda: sahte_db
    app.dependency_overrides[giris_yapan] = lambda: turist
    try:
        istemci = TestClient(app)
        ekle = istemci.post("/places/1/reviews", json={"puan": 5, "yorum_metni": "Harika manzara"})
        assert ekle.status_code == 201
        yorum_id = ekle.json()["yorum_id"]

        # Geçersiz dosya tipi reddedilmeli.
        kotu_foto = istemci.post(
            f"/reviews/{yorum_id}/photo",
            files={"photo": ("not.txt", b"merhaba", "text/plain")},
        )
        assert kotu_foto.status_code == 400

        # Geçerli PNG yüklenmeli.
        png_bayt = b"\x89PNG\r\n\x1a\n" + b"\x00" * 32
        iyi_foto = istemci.post(
            f"/reviews/{yorum_id}/photo",
            files={"photo": ("foto.png", png_bayt, "image/png")},
        )
        assert iyi_foto.status_code == 200
        assert iyi_foto.json()["foto_url"].endswith(f"/{turist.kullanici_id}/yorum_{yorum_id}.png")
        assert (tmp_path / str(turist.kullanici_id) / f"yorum_{yorum_id}.png").exists()

        rapor = istemci.post(f"/reviews/{yorum_id}/report", json={"sebep": "Spam içerik"})
        assert rapor.status_code == 201

        liste = istemci.get("/places/1/reviews?sayfa=1&sayfa_boyutu=10")
        assert liste.status_code == 200
        assert liste.json()["toplam"] == 1
    finally:
        app.dependency_overrides.clear()


def test_faz9_isletme_ve_admin_akis():
    sahte_db = _SahteDb()
    mod = _kullanici(20, "mod")
    admin = _kullanici(1, "admin")
    sahte_db.yorumlar[1] = YorumPuan(
        yorum_id=1, mekan_id=1, kullanici_id=10, puan=4, yorum_metni="Güzel", durum="yayinda",
        tarih=datetime.now(UTC)
    )

    monkeypatch_none = lambda _db, _ids: None  # noqa: E731
    import app.routers.admin as admin_router
    admin_router.puanlari_yenile = monkeypatch_none

    app.dependency_overrides[get_db] = lambda: sahte_db
    app.dependency_overrides[giris_yapan] = lambda: mod
    try:
        istemci = TestClient(app)
        saat = istemci.put(
            "/business/places/1/hours",
            json=[{"gun": 1, "acilis": "09:00:00", "kapanis": "21:00:00", "kapali_mi": False}],
        )
        assert saat.status_code == 200
        assert len(saat.json()) == 1

        spesiyal = istemci.put(
            "/business/places/1/specials",
            json=[{"ad": "Türk Kahvesi", "aciklama": "Közde", "fiyat": "95.00"}],
        )
        assert spesiyal.status_code == 200
        assert spesiyal.json()[0]["ad"] == "Türk Kahvesi"

        yanit = istemci.post("/business/reviews/1/reply", json={"yanit": "Teşekkür ederiz!"})
        assert yanit.status_code == 200
        assert yanit.json()["isletme_yaniti"] == "Teşekkür ederiz!"

        # Admin uç noktaları mod rolüne kapalı olmalı.
        yasak = istemci.get("/admin/reports")
        assert yasak.status_code == 403

        app.dependency_overrides[giris_yapan] = lambda: admin
        yeni_mekan = istemci.post(
            "/admin/places",
            json={
                "kategori_id": 1,
                "mekan_adi": "Yerebatan Sarnıcı",
                "enlem": 41.0084,
                "boylam": 28.9779,
                "fiyat_segmenti": "2",
            },
        )
        assert yeni_mekan.status_code == 201
        yeni_mekan_id = yeni_mekan.json()["mekan_id"]

        hat = istemci.post(
            "/admin/transit",
            json={
                "mekan_id": yeni_mekan_id,
                "arac_turu": "metro",
                "hat_kodu": "T1",
                "durak_adi": "Sultanahmet",
                "durak_enlem": 41.0065,
                "durak_boylam": 28.9756,
            },
        )
        assert hat.status_code == 201

        gizle = istemci.patch("/admin/reviews/1", json={"durum": "gizli"})
        assert gizle.status_code == 200
        assert gizle.json()["durum"] == "gizli"
    finally:
        app.dependency_overrides.clear()
