from functools import lru_cache

from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    env: str = "dev"
    app_database_url: str
    migrator_database_url: str
    redis_url: str = "redis://localhost:6379/0"
    # True bila worker arq berjalan: tulis data menjadwalkan hitung ulang 5 detik kemudian, dan
    # ekspor/hapus akun diantrekan. False: dikerjakan di proses API (dev dan tes).
    background_jobs: bool = False
    jwt_secret: str
    jwt_access_ttl_minutes: int = 15
    jwt_refresh_ttl_days: int = 30
    # Penyedia AI teks & OCR: 'mock' (dev/uji), 'openai', atau 'gemini'
    ai_provider: str = "mock"
    ocr_provider: str = "mock"
    openai_api_key: str | None = None
    openai_model: str = "gpt-4o-mini"
    gemini_api_key: str | None = None
    gemini_model: str = "gemini-2.5-flash"
    cors_allow_origins: str = ""
    app_env: str = "dev"
    sentry_dsn: str | None = None
    db_pool_size: int = 10
    db_max_overflow: int = 20
    # Kunci AES-256-GCM tingkat aplikasi (PRD 5.1, PDP-06): base64 dari 32 byte. Di produksi
    # berasal dari secret manager. `data_encryption_keys_old` = kunci lama untuk rotasi
    # (dipisah koma); kunci lama hanya dipakai untuk membaca.
    data_encryption_key: str | None = None
    data_encryption_keys_old: str = ""
    # Penyimpanan objek (gambar struk terenkripsi, berkas ekspor). 'local' = folder di server;
    # adaptor S3 belum dipasang.
    storage_dir: str = "./var/storage"
    export_ttl_hours: int = 24

    @field_validator("jwt_secret")
    @classmethod
    def _secret_cukup_panjang(cls, v: str) -> str:
        if len(v) < 32:
            raise ValueError("JWT_secret minimal 32 karakter")
        return v


@lru_cache
def get_settings() -> Settings:
    return Settings()  # type: ignore[call-arg]
