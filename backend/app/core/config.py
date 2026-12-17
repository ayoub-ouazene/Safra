from functools import lru_cache

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "Safra API"
    environment: str = "production"
    api_v1_prefix: str = "/api/v1"
    database_url: str
    secret_key: str
    cloudinary_cloud_name: str = ""
    cloudinary_api_key: str = ""
    cloudinary_api_secret: str = ""
    cloudinary_secure: bool = True
    cloudinary_upload_folder: str = "safra"
    firebase_service_account_json: str = ""
    cron_secret: str = ""
    brevo_api_key: SecretStr | None = Field(default=None, repr=False, exclude=True)
    brevo_sender_email: str = ""
    brevo_sender_name: str = ""
    access_token_expire_minutes: int = Field(default=15, ge=1, le=1440)
    refresh_token_expire_days: int = Field(default=30, ge=1, le=365)
    access_token_algorithm: str = "HS256"
    database_pool_size: int = Field(default=5, ge=1, le=20)
    database_max_overflow: int = Field(default=5, ge=0, le=20)

    model_config = SettingsConfigDict(
        env_file=".env",
        env_prefix="",
        extra="ignore",
    )


@lru_cache
def get_settings() -> Settings:
    return Settings()
