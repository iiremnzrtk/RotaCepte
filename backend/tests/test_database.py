from datetime import UTC, datetime, time

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import delete, func, insert, inspect, select
from sqlalchemy.exc import IntegrityError

from alembic import command
from app.database import Base, engine
from app.main import app
from app.models import (
    CalismaSaati,
    Kategori,
    Kullanici,
    Mekan,
    SeyahatRotasi,
    Spesiyal,
    UlasimHatti,
    YorumPuan,
    YorumRaporu,
)
from app.seed import KATEGORILER, seed


def kullanici(eposta="a@example.com", **kw):
    return Kullanici(
        ad_soyad="Test", eposta=eposta, sifre_hash="x", kvkk_onay_tarihi=datetime.now(UTC), **kw
    )


@pytest.fixture
def veri(db):
    k = Kategori(kategori_adi="Test", modul_turu="gastronomi")
    sahip, yazar = kullanici("sahip@example.com", rol="mod"), kullanici("yazar@example.com")
    db.add_all([k, sahip, yazar])
    db.flush()
    m = Mekan(
        kategori_id=k.kategori_id, sahip_id=sahip.kullanici_id, mekan_adi="M", enlem=41, boylam=32
    )
    db.add(m)
    db.flush()
    return k, sahip, yazar, m


def test_gecis_modellerle_ayni(alembic_cfg):
    command.check(alembic_cfg)


def test_dokuz_tablo_var():
    tablolar = set(inspect(engine).get_table_names()) - {"alembic_version"}
    assert tablolar == set(Base.metadata.tables)
    assert len(tablolar) == 9


def test_varsayilan_degerler(db, veri):
    _, _, yazar, m = veri
    db.refresh(yazar)
    db.refresh(m)
    assert (yazar.rol, yazar.tercih_dili) == ("turist", "tr")
    assert (m.ortalama_puan, m.yorum_sayisi, m.fiyat_segmenti) == (0, 0, "2")


GECERSIZ = {
    "rol": lambda m, u: kullanici(rol="misafir"),
    "eposta_buyuk_harf": lambda m, u: kullanici("YAZAR@example.com"),
    "kvkk_onaysiz": lambda m, u: Kullanici(ad_soyad="T", eposta="b@example.com", sifre_hash="x"),
    "puan_0": lambda m, u: YorumPuan(mekan_id=m, kullanici_id=u, puan=0),
    "puan_6": lambda m, u: YorumPuan(mekan_id=m, kullanici_id=u, puan=6),
    "yorum_durum": lambda m, u: YorumPuan(mekan_id=m, kullanici_id=u, puan=5, durum="x"),
    "gun_8": lambda m, u: CalismaSaati(mekan_id=m, gun=8, kapali_mi=True),
    "saatsiz_acik_gun": lambda m, u: CalismaSaati(mekan_id=m, gun=1, acilis=time(9)),
    "eksi_fiyat": lambda m, u: Spesiyal(mekan_id=m, ad="x", fiyat=-1),
    "arac_turu": lambda m, u: UlasimHatti(
        mekan_id=m, arac_turu="ucak", hat_kodu="1", durak_adi="d", durak_enlem=1, durak_boylam=1
    ),
    "durak_enlem": lambda m, u: UlasimHatti(
        mekan_id=m, arac_turu="metro", hat_kodu="1", durak_adi="d", durak_enlem=91, durak_boylam=1
    ),
    "rota_0_gun": lambda m, u: SeyahatRotasi(
        kullanici_id=u, rota_basligi="r", gun_sayisi=0, ai_program_json={}
    ),
    "olmayan_mekan": lambda m, u: YorumPuan(mekan_id=0, kullanici_id=u, puan=5),
}


@pytest.mark.parametrize("ad", GECERSIZ)
def test_gecersiz_kayit_reddedilir(db, veri, ad):
    _, _, yazar, m = veri
    db.add(GECERSIZ[ad](m.mekan_id, yazar.kullanici_id))
    with pytest.raises(IntegrityError):
        db.flush()


def test_kisi_basi_tek_yorum(db, veri):
    _, _, yazar, m = veri
    db.add(YorumPuan(mekan_id=m.mekan_id, kullanici_id=yazar.kullanici_id, puan=5))
    db.flush()
    db.add(YorumPuan(mekan_id=m.mekan_id, kullanici_id=yazar.kullanici_id, puan=4))
    with pytest.raises(IntegrityError):
        db.flush()


def test_kullanici_silinince_verileri_gider_mekani_kalir(db, veri):
    _, sahip, yazar, m = veri
    y = YorumPuan(mekan_id=m.mekan_id, kullanici_id=yazar.kullanici_id, puan=5)
    r = SeyahatRotasi(
        kullanici_id=yazar.kullanici_id,
        rota_basligi="r",
        gun_sayisi=2,
        ilgi_alanlari=["müze", "doğa"],
        ai_program_json={"gunler": [{"saat": "09:00", "yer": "Müze"}]},
    )
    db.add_all([y, r])
    db.flush()
    db.add(YorumRaporu(yorum_id=y.yorum_id, raporlayan_id=sahip.kullanici_id, sebep="spam"))
    db.flush()
    db.refresh(r)
    assert r.ilgi_alanlari == ["müze", "doğa"]
    assert r.ai_program_json["gunler"][0]["yer"] == "Müze"

    db.execute(delete(Kullanici))
    for tablo in (YorumPuan, YorumRaporu, SeyahatRotasi):
        assert db.scalar(select(func.count()).select_from(tablo)) == 0
    db.refresh(m)
    assert m.sahip_id is None


def test_mekani_olan_kategori_silinemez(db, veri):
    with pytest.raises(IntegrityError):
        db.execute(delete(Kategori))


def test_kategoriler_gecisle_gelir(db):
    satirlar = db.execute(select(Kategori.kategori_adi, Kategori.modul_turu, Kategori.ikon_kodu))
    assert {tuple(s) for s in satirlar} == set(KATEGORILER)


def test_seed_tekrar_calisinca_cogaltmaz(db):
    assert seed(db) == (0, 5)  # kategoriler geçişle gelir
    assert seed(db) == (0, 0)
    for m in db.scalars(select(Mekan)):
        assert len(m.calisma_saatleri) == 7
        assert m.ulasim_hatlari
    assert db.scalar(select(func.count()).select_from(Spesiyal)) == 4


def test_health():
    with TestClient(app) as istemci:
        yanit = istemci.get("/health")
    assert (yanit.status_code, yanit.json()) == (200, {"durum": "ok"})


def test_gecis_geri_alinip_yeniden_uygulanir(alembic_cfg):
    command.downgrade(alembic_cfg, "base")
    assert set(inspect(engine).get_table_names()) == {"alembic_version"}
    command.upgrade(alembic_cfg, "head")


def test_kategori_gecisi_var_olani_bozmaz(alembic_cfg):
    command.downgrade(alembic_cfg, "0002")
    try:
        with engine.begin() as c:
            assert c.scalar(select(func.count()).select_from(Kategori)) == 0
            c.execute(insert(Kategori).values(kategori_adi="Gastronomi", modul_turu="eski"))
        command.upgrade(alembic_cfg, "head")
        with engine.connect() as c:
            turler = dict(c.execute(select(Kategori.kategori_adi, Kategori.modul_turu)).all())
        assert len(turler) == 3
        assert turler["Gastronomi"] == "eski"
    finally:
        command.downgrade(alembic_cfg, "0002")
        command.upgrade(alembic_cfg, "head")
