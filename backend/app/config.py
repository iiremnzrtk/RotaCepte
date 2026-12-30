from pathlib import Path

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy import URL

BACKEND_DIR = Path(__file__).resolve().parent.parent


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=BACKEND_DIR / ".env", env_file_encoding="utf-8", extra="ignore"
    )

    postgres_user: str
    postgres_password: str
    postgres_db: str
    postgres_host: str = "127.0.0.1"
    postgres_port: int = 5433

    jwt_secret: SecretStr = Field(min_length=32)
    jwt_sure_dakika: int = Field(default=1440, gt=0)

    # Tarayıcıdan erişebilecek site adresleri, virgülle ayrılır. Boşsa CORS kapalıdır.
    cors_kaynaklari: str = ""

    # Boşsa /ai uç noktaları 503 döner.
    gemini_api_key: SecretStr = SecretStr("")
    gemini_model: str = "gemini-2.5-flash"
    gemini_tts_model: str = "gemini-2.5-flash-preview-tts"
    ai_dakika_siniri: int = Field(default=10, gt=0)  # kullanıcı ve uç nokta başına

    # Yalnızca app.admin_olustur kullanır.
    admin_ad_soyad: str = "Sistem Yöneticisi"
    admin_eposta: str = ""
    admin_parola: SecretStr = SecretStr("")

    # Faz 5 & Faz 9: Sesli rehber ve fotoğraf depolama ayarları
    ses_rehber_dizini: Path = BACKEND_DIR / "storage" / "audio_guides"
    storage_dizini: Path = BACKEND_DIR / "storage" / "review_photos"
    firebase_storage_bucket: str = ""

    @property
    def database_url(self) -> URL:
        # URL.create, paroladaki özel karakterleri doğru biçimde kaçırır.
        return URL.create(
            "postgresql+psycopg",
            username=self.postgres_user,
            password=self.postgres_password,
            host=self.postgres_host,
            port=self.postgres_port,
            database=self.postgres_db,
        )


settings = Settings()
