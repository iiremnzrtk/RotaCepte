"""AI planlayıcının mekân seçimi: tek şehir, dengeli kategori, uydurma numara."""

import json
from datetime import UTC, datetime

import pytest
from sqlalchemy import select

from app.models import Kategori, Kullanici, Mekan
from app.schemas.rota import AiProgramSemasi
from app.services import hiz_siniri
from app.services.guvenlik import token_uret


@pytest.fixture
def uret(db, istemci, monkeypatch):
    """İsteği gönderir; (yanıt, Gemini'ye giden mekân listesi) döndürür."""
    hiz_siniri.sifirla()
    kategoriler = {k.modul_turu: k.kategori_id for k in db.scalars(select(Kategori))}

    def ekle(il, modul, adet, fiyat="2"):
        db.add_all(
            Mekan(kategori_id=kategoriler[modul], mekan_adi=f"{il} {modul} {i}", adres=f"Semt, {il}",
                  enlem=38 + i / 1000, boylam=27, fiyat_segmenti=fiyat)
            for i in range(adet)
        )  # fmt: skip

    ekle("Bartın", "gezi_kultur", 20)
    ekle("İzmir", "gastronomi", 60)
    ekle("İzmir", "gezi_kultur", 30)
    ekle("İzmir", "kisisel_bakim", 10, fiyat="3")
    db.add(Mekan(kategori_id=kategoriler["gastronomi"], mekan_adi="Merkezdeki", adres="Bartın Merkez",
                 enlem=41.6, boylam=32.3))  # fmt: skip
    kisi = Kullanici(ad_soyad="Deneme", eposta="rota@example.com", sifre_hash="x",
                     kvkk_onay_tarihi=datetime.now(UTC))  # fmt: skip
    db.add(kisi)
    db.flush()
    giden: list[list[dict]] = []

    def sahte(_sema, *, iletiler, **_):
        giden.append(json.loads(iletiler[0].metin.split("mekânları kullan: ", 1)[1]))
        durak = {"saat": "09:00", "mekan_adi": "X", "aktivite": "Gezi", "sure_dakika": 60}
        duraklar = [durak | {"mekan_id": giden[-1][0]["mekan_id"]}, durak | {"mekan_id": 999_999}]
        return AiProgramSemasi.model_validate(
            {"rota_basligi": "R", "ozet": "", "gunler": [{"gun": 1, "tema": "", "duraklar": duraklar}]}
        )

    monkeypatch.setattr("app.services.ai_rota.gemini.json_uret", sahte)
    baslik = {"Authorization": f"Bearer {token_uret(kisi.kullanici_id)}"}

    def _uret(**govde):
        yanit = istemci.post("/ai/routes/generate", json={"gun_sayisi": 1} | govde, headers=baslik)
        return yanit, giden[-1] if giden else []

    return _uret


def test_sehir_verilmezse_en_cok_mekani_olan_il(uret):
    yanit, liste = uret()
    assert yanit.status_code == 201
    assert len(liste) == 30
    assert {m["adres"] for m in liste} == {"Semt, İzmir"}
    # Kafe ve restoranlar çoğunlukta olsa da gezi yerleri listede yer bulur.
    assert sum("gezi_kultur" in m["mekan_adi"] for m in liste) >= 15


@pytest.mark.parametrize("sehir", ["Bartın", "bartin", "BARTIN"])
def test_secilen_sehir(uret, sehir):
    yanit, liste = uret(sehir=sehir)
    assert yanit.status_code == 201
    assert {m["adres"] for m in liste} == {"Semt, Bartın", "Bartın Merkez"}


def test_butceyi_asan_mekan_onerilmez(uret):
    assert all(m["fiyat_segmenti"] <= "2" for m in uret(butce="2")[1])
    assert any(m["fiyat_segmenti"] == "3" for m in uret(butce="3")[1])


def test_uydurma_mekan_numarasi_temizlenir(uret):
    yanit, liste = uret()
    duraklar = yanit.json()["ai_program_json"]["gunler"][0]["duraklar"]
    assert [d["mekan_id"] for d in duraklar] == [liste[0]["mekan_id"], None]


def test_mekani_olmayan_sehir_404(uret):
    yanit, liste = uret(sehir="Muş")
    assert (yanit.status_code, liste) == (404, [])
