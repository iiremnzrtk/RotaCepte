"""Testler geliştirme veritabanına dokunmaz; ayrı bir "<ad>_test" veritabanı kullanır."""

import os

os.environ["JWT_SECRET"] = "yalnizca-testlerde-kullanilan-anahtar"
os.environ["GEMINI_API_KEY"] = ""  # testler gerçek Gemini'ye istek atmasın
os.environ["GEMINI_MODEL"] = "test-modeli"
os.environ["AI_DAKIKA_SINIRI"] = "10"

from app.config import BACKEND_DIR, Settings  # noqa: E402

os.environ["POSTGRES_DB"] = f"{Settings().postgres_db}_test"

import app.config  # noqa: E402

app.config.settings = Settings()

import pytest  # noqa: E402
from alembic.config import Config  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402
from sqlalchemy import create_engine, text  # noqa: E402
from sqlalchemy.orm import Session  # noqa: E402

from alembic import command  # noqa: E402
from app.database import engine, get_db  # noqa: E402
from app.main import app as api  # noqa: E402


@pytest.fixture(scope="session")
def alembic_cfg() -> Config:
    return Config(BACKEND_DIR / "alembic.ini")


@pytest.fixture(scope="session", autouse=True)
def test_veritabani(alembic_cfg):
    ad = engine.url.database
    assert ad.endswith("_test")
    yonetim = create_engine(engine.url.set(database="postgres"), isolation_level="AUTOCOMMIT")
    with yonetim.connect() as c:
        c.execute(text(f'DROP DATABASE IF EXISTS "{ad}" WITH (FORCE)'))
        c.execute(text(f'CREATE DATABASE "{ad}"'))
    command.upgrade(alembic_cfg, "head")
    yield
    engine.dispose()
    with yonetim.connect() as c:
        c.execute(text(f'DROP DATABASE "{ad}" WITH (FORCE)'))
    yonetim.dispose()


@pytest.fixture
def db():
    """Her test sonunda geri alınan oturum."""
    with engine.connect() as c:
        islem = c.begin()
        with Session(c, join_transaction_mode="create_savepoint") as oturum:
            yield oturum
        islem.rollback()


@pytest.fixture
def istemci(db):
    api.dependency_overrides[get_db] = lambda: db
    yield TestClient(api)
    api.dependency_overrides.clear()
