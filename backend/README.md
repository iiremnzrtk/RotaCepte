# RotaCepte Backend

FastAPI, SQLAlchemy, Alembic ve PostgreSQL 17. Python 3.12 ve Docker Desktop gerekir.

## Kurulum (PowerShell, `backend` klasöründe)

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
Copy-Item .env.example .env   # .env yoksa; sonra içindeki parolayı değiştir
docker compose up -d --wait
alembic upgrade head
python -m app.seed
uvicorn app.main:app --reload
```

- API belgeleri: http://127.0.0.1:8000/docs
- Bağlantı kontrolü: http://127.0.0.1:8000/health
- Veritabanı yalnızca bu bilgisayardan, 5433 portundan erişilir.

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
| `alembic/versions` | Veritabanı geçişleri |

Tabloların diyagramı: [docs/er-diyagrami.md](../docs/er-diyagrami.md)
