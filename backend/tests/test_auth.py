import json
from datetime import UTC, datetime, timedelta

import jwt
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import func, select

from app.admin_olustur import admin_olustur
from app.config import settings
from app.database import get_db
from app.main import app
from app.models import Kategori, Kullanici, Mekan, SeyahatRotasi, YorumPuan, YorumRaporu
from app.services.guvenlik import parola_dogru, parola_hashle, token_uret
from app.yetki import OpsiyonelKullanici, YonetilenMekan

KAYIT = {
    "ad_soyad": "Ayşe Yılmaz",
    "eposta": "Ayse@Example.com",
    "parola": "gizli-parola-1",
    "tercih_dili": "en",
    "kvkk_onay": True,
}
GIRIS = {"eposta": KAYIT["eposta"], "parola": KAYIT["parola"]}


@pytest.fixture
def istemci(db):
    app.dependency_overrides[get_db] = lambda: db
    yield TestClient(app)
    app.dependency_overrides.clear()


@pytest.fixture
def ekle(db):
    def _ekle(eposta, rol="turist"):
        k = Kullanici(
            ad_soyad="Test",
            eposta=eposta,
            sifre_hash="x",
            rol=rol,
            kvkk_onay_tarihi=datetime.now(UTC),
        )
        db.add(k)
        db.flush()
        return k

    return _ekle


def baslik(kullanici):
    return {"Authorization": f"Bearer {token_uret(kullanici.kullanici_id)}"}


def mekan_ekle(db, sahip=None):
    kategori = db.scalar(select(Kategori)) or Kategori(kategori_adi="T", modul_turu="t")
    db.add(kategori)
    db.flush()
    m = Mekan(
        kategori_id=kategori.kategori_id,
        sahip_id=sahip and sahip.kullanici_id,
        mekan_adi="M",
        enlem=41,
        boylam=32,
    )
    db.add(m)
    db.flush()
    return m


def test_parola_hash():
    h = parola_hashle("abc")
    assert h.startswith("$argon2id$") and h != parola_hashle("abc")
    assert parola_dogru("abc", h)
    assert not parola_dogru("abd", h)
    assert not parola_dogru("kayitli-olmayan-hesap", None)


def test_kayit_giris_profil_dil(istemci, db):
    y = istemci.post("/auth/register", json=KAYIT | {"rol": "admin"})
    assert y.status_code == 201, y.text
    profil = y.json()
    assert (profil["rol"], profil["eposta"]) == ("turist", "ayse@example.com")
    assert profil["tercih_dili"] == "en"
    assert "parola" not in y.text and "hash" not in y.text
    kayit = db.get(Kullanici, profil["kullanici_id"])
    assert KAYIT["parola"] not in kayit.sifre_hash

    y = istemci.post("/auth/login", json=GIRIS)
    assert y.status_code == 200
    b = {"Authorization": f"Bearer {y.json()['access_token']}"}
    assert istemci.get("/users/me", headers=b).json() == profil

    y = istemci.patch("/users/me/language", json={"tercih_dili": "de"}, headers=b)
    assert (y.status_code, y.json()["tercih_dili"]) == (200, "de")
    y = istemci.patch("/users/me/language", json={"tercih_dili": "almanca"}, headers=b)
    assert y.status_code == 422


def test_kvkk_onayi_yoksa_kayit_acilmaz(istemci, db):
    assert istemci.post("/auth/register", json=KAYIT | {"kvkk_onay": False}).status_code == 400
    onaysiz = {k: v for k, v in KAYIT.items() if k != "kvkk_onay"}
    assert istemci.post("/auth/register", json=onaysiz).status_code == 422
    assert db.scalar(select(func.count()).select_from(Kullanici)) == 0


@pytest.mark.parametrize(
    "degisen",
    [
        {"eposta": "eposta-degil"},
        {"eposta": "a" * 60 + "@" + "b" * 60 + "." + "c" * 60 + ".com"},
        {"parola": "kisa"},
        {"parola": "a" * 129},
        {"ad_soyad": "   "},
        {"ad_soyad": "Ay\u0000şe"},
        {"tercih_dili": "TR"},
    ],
)
def test_gecersiz_kayit(istemci, degisen):
    assert istemci.post("/auth/register", json=KAYIT | degisen).status_code == 422


def test_bozuk_unicode_ve_parola_yanitta_donmez(istemci):
    for yol, alan in (("register", "parola"), ("register", "ad_soyad"), ("login", "parola")):
        govde = json.dumps(KAYIT | {alan: "gecersiz\ud800"})
        y = istemci.post(
            f"/auth/{yol}", content=govde, headers={"Content-Type": "application/json"}
        )
        assert y.status_code == 422, (yol, alan)
        assert y.json()["detail"][0]["loc"] == ["body", alan]
    y = istemci.post("/auth/register", json=KAYIT | {"parola": "kisa123"})
    assert y.status_code == 422 and "kisa123" not in y.text


def test_ayni_eposta_ikinci_kez_kaydolamaz(istemci):
    assert istemci.post("/auth/register", json=KAYIT).status_code == 201
    y = istemci.post("/auth/register", json=KAYIT | {"eposta": "AYSE@example.com"})
    assert y.status_code == 409


def test_hatali_giris_ayni_yaniti_verir(istemci):
    istemci.post("/auth/register", json=KAYIT)
    yanlis = istemci.post("/auth/login", json=GIRIS | {"parola": "yanlis-parola"})
    yok = istemci.post("/auth/login", json=GIRIS | {"eposta": "yok@example.com"})
    assert yanlis.status_code == yok.status_code == 401
    assert yanlis.json() == yok.json()


def _token(anahtar=None, alg="HS256", **icerik):
    icerik = {"exp": datetime.now(UTC) + timedelta(hours=1)} | icerik
    return jwt.encode(icerik, anahtar or settings.jwt_secret.get_secret_value(), algorithm=alg)


def test_gecersiz_tokenlar(istemci, ekle):
    kimlik = str(ekle("a@example.com").kullanici_id)
    dogru = _token(sub=kimlik)
    kotuler = [
        "bozuk",
        _token(sub=kimlik, exp=datetime.now(UTC) - timedelta(seconds=1)),
        _token("baska-bir-anahtar-baska-bir-anahtar", sub=kimlik),
        jwt.encode({"sub": kimlik, "exp": 9999999999}, "", algorithm="none"),
        jwt.encode({"sub": kimlik}, settings.jwt_secret.get_secret_value(), algorithm="HS256"),
        _token(sub="abc"),
        _token(sub="999999999"),
    ]
    assert istemci.get("/users/me", headers={"Authorization": f"Bearer {dogru}"}).is_success
    for t in kotuler:
        y = istemci.get("/users/me", headers={"Authorization": f"Bearer {t}"})
        assert y.status_code == 401, t


KORUMALI = [
    ("GET", "/users/me"),
    ("PATCH", "/users/me/language"),
    ("DELETE", "/users/me"),
    ("PATCH", "/admin/users/1/role"),
]


@pytest.mark.parametrize("yontem,yol", KORUMALI)
def test_misafir_korumali_uca_giremez(istemci, yontem, yol):
    y = istemci.request(yontem, yol)
    assert y.status_code == 401
    assert y.headers["WWW-Authenticate"] == "Bearer"


def test_rol_degistirme(istemci, ekle):
    admin, mod, turist = ekle("a@x.com", "admin"), ekle("m@x.com", "mod"), ekle("t@x.com")
    yol = f"/admin/users/{turist.kullanici_id}/role"
    for yetkisiz in (mod, turist):
        y = istemci.patch(yol, json={"rol": "admin"}, headers=baslik(yetkisiz))
        assert y.status_code == 403

    b = baslik(admin)
    y = istemci.patch(yol, json={"rol": "mod"}, headers=b)
    assert (y.status_code, y.json()["rol"]) == (200, "mod")
    assert istemci.patch(yol, json={"rol": "misafir"}, headers=b).status_code == 422
    kendi = f"/admin/users/{admin.kullanici_id}/role"
    assert istemci.patch(kendi, json={"rol": "turist"}, headers=b).status_code == 400
    yok = "/admin/users/999999999/role"
    assert istemci.patch(yok, json={"rol": "mod"}, headers=b).status_code == 404
    buyuk = "/admin/users/99999999999/role"
    assert istemci.patch(buyuk, json={"rol": "mod"}, headers=b).status_code == 422


def test_rol_dusunce_eski_token_yetkisini_kaybeder(istemci, ekle, db):
    eski_admin = ekle("a@x.com", "admin")
    b = baslik(eski_admin)
    eski_admin.rol = "turist"
    db.flush()
    assert istemci.patch("/admin/users/1/role", json={"rol": "mod"}, headers=b).status_code == 403


def test_mekan_yonetimi_ve_misafir(db, ekle):
    """Bu bağımlılıkları kullanan uç noktalar sonraki fazlarda; burada deneme uygulamasıyla."""
    deneme = FastAPI()
    deneme.dependency_overrides[get_db] = lambda: db

    @deneme.get("/mekan/{mekan_id}")
    def _mekan(mekan: YonetilenMekan) -> int:
        return mekan.mekan_id

    @deneme.get("/acik")
    def _acik(kullanici: OpsiyonelKullanici) -> str:
        return kullanici.rol if kullanici else "misafir"

    c = TestClient(deneme)
    admin, mod, turist = ekle("a@x.com", "admin"), ekle("m@x.com", "mod"), ekle("t@x.com")
    modun, baskasinin, sahipsiz = mekan_ekle(db, mod), mekan_ekle(db, turist), mekan_ekle(db)

    def durum(mekan_id, kullanici=None):
        return c.get(
            f"/mekan/{mekan_id}", headers=baslik(kullanici) if kullanici else {}
        ).status_code

    assert durum(modun.mekan_id, mod) == 200
    assert durum(baskasinin.mekan_id, mod) == durum(sahipsiz.mekan_id, mod) == 403
    assert durum(baskasinin.mekan_id, turist) == 403  # sahibi olsa da rolü mod değil
    assert durum(modun.mekan_id, admin) == durum(sahipsiz.mekan_id, admin) == 200
    assert durum(999999999, admin) == 404
    assert durum(modun.mekan_id) == 401

    assert c.get("/acik").json() == "misafir"
    assert c.get("/acik", headers=baslik(turist)).json() == "turist"
    assert c.get("/acik", headers={"Authorization": "Bearer bozuk"}).status_code == 401


def test_hesap_silme(istemci, ekle, db):
    silinen, a, b = ekle("s@x.com", "mod"), ekle("a@x.com"), ekle("b@x.com")
    ortak, tek, ilgisiz = mekan_ekle(db, silinen), mekan_ekle(db), mekan_ekle(db)
    ilgisiz.ortalama_puan, ilgisiz.yorum_sayisi = 3, 7
    for m in (ortak, tek):
        m.ortalama_puan, m.yorum_sayisi = 1, 9

    def yorum(m, k, puan, **kw):
        y = YorumPuan(mekan_id=m.mekan_id, kullanici_id=k.kullanici_id, puan=puan, **kw)
        db.add(y)
        db.flush()
        return y

    silinen_yorum = yorum(ortak, silinen, 1)
    kalan_yorum = yorum(ortak, a, 4)
    yorum(ortak, b, 5)
    yorum(ortak, ekle("c@x.com"), 1, durum="gizli")
    yorum(tek, silinen, 5)
    db.add_all(
        [
            YorumRaporu(
                yorum_id=silinen_yorum.yorum_id, raporlayan_id=a.kullanici_id, sebep="spam"
            ),
            YorumRaporu(
                yorum_id=kalan_yorum.yorum_id, raporlayan_id=silinen.kullanici_id, sebep="spam"
            ),
            SeyahatRotasi(
                kullanici_id=silinen.kullanici_id,
                rota_basligi="r",
                gun_sayisi=1,
                ai_program_json={},
            ),
        ]
    )
    db.flush()

    h = baslik(silinen)
    assert istemci.delete("/users/me", headers=h).status_code == 204
    db.expire_all()

    assert db.scalar(select(Kullanici).where(Kullanici.eposta == "s@x.com")) is None
    assert db.scalar(select(func.count()).select_from(YorumPuan)) == 3
    for tablo in (YorumRaporu, SeyahatRotasi):
        assert db.scalar(select(func.count()).select_from(tablo)) == 0
    assert (float(ortak.ortalama_puan), ortak.yorum_sayisi) == (4.5, 2)
    assert (tek.ortalama_puan, tek.yorum_sayisi) == (0, 0)
    assert (ilgisiz.ortalama_puan, ilgisiz.yorum_sayisi) == (3, 7)
    assert ortak.sahip_id is None
    assert istemci.get("/users/me", headers=h).status_code == 401


def _ayar(**kw):
    varsayilan = {"admin_eposta": "Yonetici@example.com", "admin_parola": "admin-parola-1"}
    return type(settings)(**(varsayilan | kw))


def test_admin_olustur(istemci, db):
    assert admin_olustur(db, _ayar())
    assert not admin_olustur(db, _ayar(admin_eposta="baska@example.com"))
    y = istemci.post(
        "/auth/login", json={"eposta": "yonetici@example.com", "parola": "admin-parola-1"}
    )
    b = {"Authorization": f"Bearer {y.json()['access_token']}"}
    assert istemci.get("/users/me", headers=b).json()["rol"] == "admin"


def test_admin_olustur_hatalari(db, ekle):
    with pytest.raises(SystemExit, match="ADMIN_EPOSTA, ADMIN_PAROLA"):
        admin_olustur(db, _ayar(admin_eposta="", admin_parola="kisa"))
    ekle("yonetici@example.com")
    with pytest.raises(SystemExit, match="zaten kayıtlı"):
        admin_olustur(db, _ayar())
