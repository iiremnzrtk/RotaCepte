# RotaCepte Backend

FastAPI, SQLAlchemy, Alembic ve PostgreSQL 17. Python 3.12 ve Docker Desktop gerekir.

## Kurulum (PowerShell, `backend` klasöründe)

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
Copy-Item .env.example .env   # .env yoksa; sonra parolayı değiştir, JWT_SECRET üret
docker compose up -d --wait
alembic upgrade head
python -m app.seed
uvicorn app.main:app --reload
```

- API belgeleri: http://127.0.0.1:8000/docs
- Bağlantı kontrolü: http://127.0.0.1:8000/health
- Veritabanı yalnızca bu bilgisayardan, 5433 portundan erişilir.

## Kimlik ve roller

`POST /auth/login` yanıtındaki `access_token`, korumalı uç noktalara `Authorization: Bearer <token>` başlığıyla gönderilir. Süresi 24 saattir (`JWT_SURE_DAKIKA`).

İlk admin için `.env` içinde `ADMIN_EPOSTA` ve `ADMIN_PAROLA` değerlerini doldur, sonra:

```powershell
python -m app.admin_olustur
```

Hesap açılınca parolayı `.env` dosyasından sil. Admin, diğer rolleri `PATCH /admin/users/{kullanici_id}/role` ile verir.

Yeni uç noktalarda rol kontrolü için `app/yetki.py` kullanılır:

| İhtiyaç | Bağımlılık |
| :--- | :--- |
| Misafire de açık | `kullanici: OpsiyonelKullanici` (misafirde `None`) |
| Giriş yapmış herkes | `kullanici: GirisYapan` |
| Belirli roller | `Depends(rol_gerekli("admin"))` |
| Mekânın sahibi (`mod`) veya admin | `mekan: YonetilenMekan` |

Yorum ekleyen, değiştiren veya silen kod, ardından `app/services/kullanici.py` içindeki `puanlari_yenile` fonksiyonunu çağırmalıdır.

## Mekân ve ulaşım

Hepsi misafire açıktır, token gerekmez.

| Uç nokta | İş |
| :--- | :--- |
| `GET /categories` | Kategoriler |
| `GET /places` | Arama: `enlem` + `boylam` + `yaricap_km`, `kategori_id`, `butce`, `q`, `sayfa`, `sayfa_boyutu` |
| `GET /places/{mekan_id}` | Detay: saatler, spesiyaller, puan, ulaşım hatları |
| `GET /transit/route?mekan_id=` | Mekâna giden hatlar, durak ve aktarma (`arac_turu` ile süzülür) |

- Konum verilirse sonuçlar yakından uzağa, verilmezse puana göre sıralanır.
- Kelime araması büyük/küçük harfe ve Türkçe karaktere duyarsızdır.
- Mesafeler kuş uçuşudur, yürüme süresi tahminidir (dakikada 80 metre).
- Kod içinden arama için `app/services/mekan.py` içindeki `mekan_ara` kullanılır.

## API sözleşmesi

Uç nokta veya şema değişince `docs/api/openapi.json` dosyasını yenile, yoksa test hata verir:

```powershell
python -m app.openapi_aktar
```

## Test

```powershell
pytest
```

Testler ayrı bir `rotacepte_test` veritabanı açıp siler, geliştirme verisine dokunmaz.

## Tablo değişikliği

Modeli `app/models` içinde değiştir, sonra:

```powershell
alembic revision --autogenerate -m "kisa aciklama"
alembic upgrade head
```

Üretilen geçiş dosyasını uygulamadan önce oku.

## Klasörler

| Klasör | İçerik |
| :--- | :--- |
| `app/models` | Veritabanı tabloları |
| `app/schemas` | İstek ve yanıt şemaları |
| `app/routers` | API uç noktaları |
| `app/services` | İş kuralları |
| `app/yetki.py` | Giriş ve rol kontrolü |
| `alembic/versions` | Veritabanı geçişleri |

Tabloların diyagramı: [docs/er-diyagrami.md](../docs/er-diyagrami.md)
