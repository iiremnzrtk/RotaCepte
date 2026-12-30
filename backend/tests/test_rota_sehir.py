"""AI planlayıcının mekân seçimi: il, bütçe, denge, uydurma numara."""

import json
from datetime import UTC, datetime, time

import pytest
from sqlalchemy import select

from app.models import CalismaSaati, Kategori, Kullanici, Mekan
from app.schemas.rota import AiProgramSemasi
from app.services import hiz_siniri
from app.services.guvenlik import token_uret
from app.services.mekan import kelimeyle_bul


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


def test_secilen_il_ve_denge(uret):
    yanit, liste = uret(il="İzmir")
    assert yanit.status_code == 201
    assert len(liste) == 30
    assert {m["adres"] for m in liste} == {"Semt, İzmir"}
    assert sum("gezi_kultur" in m["mekan_adi"] for m in liste) == 18


def test_il_merkezi_yazilan_adres(uret):
    assert {m["adres"] for m in uret(il="Bartın")[1]} == {"Semt, Bartın", "Bartın Merkez"}


def test_uzun_rotada_liste_buyur(uret):
    assert len(uret(il="İzmir", gun_sayisi=5)[1]) == 60


def test_merkeze_yakin_olan_once(uret):
    gezi = [m["mekan_adi"] for m in uret(il="İzmir")[1] if "gezi_kultur" in m["mekan_adi"]]
    # Enlem sırayla artıyor, ortanca 60 restoran yüzünden 25'inci dolayında.
    assert "İzmir gezi_kultur 25" in gezi and "İzmir gezi_kultur 0" not in gezi


def test_butceyi_asan_mekan_onerilmez(uret):
    assert all(m["fiyat_segmenti"] <= "2" for m in uret(il="İzmir", butce="2", gun_sayisi=7)[1])
    assert any(m["fiyat_segmenti"] == "3" for m in uret(il="İzmir", butce="3", gun_sayisi=7)[1])


def test_uydurma_mekan_numarasi_temizlenir(uret):
    yanit, liste = uret(il="İzmir")
    duraklar = yanit.json()["ai_program_json"]["gunler"][0]["duraklar"]
    assert [d["mekan_id"] for d in duraklar] == [liste[0]["mekan_id"], None]


def test_mekani_olmayan_sehir_404(uret):
    yanit, liste = uret(il="Muş")
    assert (yanit.status_code, liste) == (404, [])


def test_kapali_gune_durak_konmaz(uret, db):
    """2027-01-04 pazartesi: pazartesi kapalı mekân 1. günden çıkar, saat listesi güne çevrilir."""
    govde = {"il": "Bartın", "gun_sayisi": 2}
    ilk = uret(**govde)[1][0]
    assert "saatler" not in ilk
    mekan = db.get(Mekan, ilk["mekan_id"])
    mekan.calisma_saatleri = [CalismaSaati(gun=1, kapali_mi=True)] + [
        CalismaSaati(gun=g, kapali_mi=False, acilis=time(9), kapanis=time(17)) for g in range(2, 8)
    ]
    db.flush()

    def duraklar(tarih):
        yanit, liste = uret(**govde, baslangic_tarihi=tarih)
        program = yanit.json()["ai_program_json"]
        assert program["baslangic_tarihi"] == tarih
        return liste[0], [d["mekan_id"] for d in program["gunler"][0]["duraklar"]]

    pazartesi, kalan = duraklar("2027-01-04")
    assert {pazartesi["saatler"], *pazartesi["farkli_gunler"].values()} == {"kapalı", "09:00-17:00"}
    assert kalan == [None]
    sali, kalan = duraklar("2027-01-05")
    assert sali["saatler"] == "09:00-17:00" and "farkli_gunler" not in sali
    assert kalan == [ilk["mekan_id"], None]


def test_izmit_sorusu_izmire_gitmez(uret, db):
    kategori = db.scalar(select(Kategori.kategori_id))
    izmit = Mekan(kategori_id=kategori, mekan_adi="Saat Kulesi", adres="Kemalpaşa, İzmit, Kocaeli",
                  enlem=40.76, boylam=29.92)  # fmt: skip
    db.add(izmit)
    db.flush()
    assert kelimeyle_bul(db, "İzmit'te gezilecek yerler neler?")[0] == izmit.mekan_id
    izmir = kelimeyle_bul(db, "İzmir'de gezilecek yerler neler?")
    assert izmir and izmit.mekan_id not in izmir
