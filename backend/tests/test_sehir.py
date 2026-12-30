"""Şehir verisi: OSM dönüşümü, çalışma saati çözümü ve yükleme."""

import json
from datetime import time

import pytest
from sqlalchemy import func, select

from app.models import Mekan
from app.osm_cek import VERI_DIZINI, donustur, saatleri_coz
from app.sehir_yukle import eksikleri_tamamla, sehir_yukle
from app.services.ai_rota import _aday_mekanlar

IZMIR = VERI_DIZINI / "35.json"


def _ozet(metin):
    return {s["gun"]: (s["acilis"], s["kapanis"]) for s in saatleri_coz(metin) if "acilis" in s}


@pytest.mark.parametrize(
    ("metin", "beklenen"),
    [
        ("Mo-Sa 09:00-18:00", {g: ("09:00", "18:00") for g in range(1, 7)}),
        ("10:00-02:00", {g: ("10:00", "02:00") for g in range(1, 8)}),
        ("24/7", {g: ("00:00", "00:00") for g in range(1, 8)}),
        ("Tu-Su 12:00-24:00", {g: ("12:00", "00:00") for g in range(2, 8)}),
        ("Mo-Sa 11:00-21:00,Su off", {g: ("11:00", "21:00") for g in range(1, 7)}),
        ("Fr-Mo 10:00-11:00", {g: ("10:00", "11:00") for g in (1, 5, 6, 7)}),
        ("Sa,Su 10:00-11:00; Mo off", {g: ("10:00", "11:00") for g in (6, 7)}),
        # Çözülemeyen biçim yanlış saat göstermektense boş kalır.
        ("Mo-Fr 09:00-12:00,13:00-18:00", {}),
        ("Mar-Oct 09:00-18:00", {}),
        ("sunrise-sunset", {}),
        ("off", {}),
        (None, {}),
    ],
)
def test_saatleri_coz(metin, beklenen):
    assert _ozet(metin) == beklenen


def _oge(ad, no=1, tarih="2026-06-01", **etiket):
    return {"type": "node", "id": no, "lat": 38.4, "lon": 27.1 + no / 100,
            "timestamp": tarih + "T00:00:00Z", "tags": {"name": ad} | etiket}  # fmt: skip


def test_donustur_eski_ve_kapali_isletmeyi_almaz():
    ogeler = [
        _oge("Yeni", 1, amenity="cafe"),
        _oge("Eski", 2, "2020-01-01", amenity="cafe"),
        _oge("Kontrol Edilmiş", 3, "2020-01-01", amenity="cafe", check_date="2026-05-01"),
        _oge("Kapandı", 4, amenity="cafe", **{"disused:amenity": "cafe"}),
        _oge("Kapalı", 5, amenity="cafe", opening_hours="off"),
        _oge("Eski Müze", 6, "2015-01-01", tourism="museum"),
        _oge("Yeni", 1, amenity="cafe"),
    ]
    adlar = [m["ad"] for m in donustur(ogeler, "İzmir", "2026-01-01")]
    assert sorted(adlar) == ["Eski Müze", "Kontrol Edilmiş", "Yeni"]


def test_izmir_yuklenir_ve_tekrar_eklenmez(db, istemci):
    beklenen = len(json.loads(IZMIR.read_text(encoding="utf-8"))["mekanlar"])
    assert sehir_yukle(db, IZMIR) == beklenen > 500
    # Yöneticinin sildiği mekân sonraki açılışta geri gelmemeli.
    db.delete(db.scalars(select(Mekan).limit(1)).one())
    db.flush()
    assert sehir_yukle(db, IZMIR) == 0
    assert db.scalar(select(func.count()).select_from(Mekan)) == beklenen - 1

    yanit = istemci.get("/places", params={"q": "saat kulesi konak"}).json()
    assert [m["mekan_adi"] for m in yanit["sonuclar"]] == ["İzmir Saat Kulesi"]


def test_rota_yalnizca_secilen_ilin_mekanlarini_kullanir(db):
    for dosya in (IZMIR, VERI_DIZINI / "41.json"):
        assert sehir_yukle(db, dosya) > 100
    adaylar = _aday_mekanlar(db, "Kocaeli")
    assert len(adaylar) == 30
    assert all(m.adres.endswith("Kocaeli") for m in adaylar)
    # Elle hazırlanan fotoğraflı yerler öne geçer, işletmeler de listede kalır.
    assert adaylar[0].kapak_foto_url
    assert {"gezi_kultur", "gastronomi"} == {m.kategori.modul_turu for m in adaylar}
    assert _aday_mekanlar(db, "Olmayan") == []


@pytest.mark.parametrize("dosya", sorted(VERI_DIZINI.glob("*.json")), ids=lambda d: d.stem)
def test_her_sehir_dosyasi_yuklenir(db, dosya):
    il = json.loads(dosya.read_text(encoding="utf-8"))["il"]
    assert sehir_yukle(db, dosya) > 50
    mekanlar = db.scalars(select(Mekan)).all()
    # Rota ve şehir filtresi ili adresin sonundan tanır.
    assert all(m.adres.endswith(il) for m in mekanlar)
    assert len(_aday_mekanlar(db, il)) == 30


def test_yuklenmis_sehrin_eksikleri_tamamlanir(db, tmp_path):
    def dosya(**ek):
        ortak = {"kategori": "Gezi & Kültür", "aciklama": "", "adres": "Konak, İzmir", "saatler": []}
        kayitlar = [
            ortak | {"ad": ad, "enlem": 38 + i, "boylam": 27.0} | ek.get(ad, {})
            for i, ad in enumerate(("Boş", "Eski", "Elle"))
        ]
        yol = tmp_path / "x.json"
        yol.write_text(json.dumps({"mekanlar": kayitlar}), encoding="utf-8")
        return yol

    def hafta(kapanis):
        return [{"gun": g, "acilis": "09:00", "kapanis": kapanis} for g in range(1, 7)] + [{"gun": 7}]

    ilk = {"saatler": hafta("23:00")}
    assert sehir_yukle(db, dosya(Eski=ilk, Elle=ilk)) == 3
    mekanlar = {m.mekan_adi: m for m in db.scalars(select(Mekan).where(Mekan.adres == "Konak, İzmir"))}
    mekanlar["Elle"].kapak_foto_url = "https://ornek/elle.jpg"
    mekanlar["Elle"].calisma_saatleri[0].kapanis = time(20)
    db.flush()

    yeni = {"foto": "https://ornek/yeni.jpg", "saatler": hafta("17:30")}
    guncel = dosya(Boş=yeni, Eski=yeni | {"eski_saatler": hafta("23:00")},
                   Elle=yeni | {"eski_saatler": hafta("23:00")})  # fmt: skip
    assert eksikleri_tamamla(db, guncel) == 2
    db.expire_all()
    for ad in ("Boş", "Eski"):
        assert mekanlar[ad].kapak_foto_url == "https://ornek/yeni.jpg"
        assert [s.kapanis for s in mekanlar[ad].calisma_saatleri] == [time(17, 30)] * 6 + [None]
    assert mekanlar["Elle"].kapak_foto_url == "https://ornek/elle.jpg"
    assert mekanlar["Elle"].calisma_saatleri[0].kapanis == time(20)
    assert eksikleri_tamamla(db, guncel) == 0


def test_izmir_fotograflarinin_sahibi_yazili():
    fotolar = [m["foto"] for m in json.loads(IZMIR.read_text(encoding="utf-8"))["mekanlar"] if "foto" in m]
    assert len(fotolar) > 100
    for foto in fotolar:
        assert foto.startswith("https://") and len(foto) <= 500
        assert foto.endswith("Wikimedia Commons")
