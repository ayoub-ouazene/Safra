from functools import lru_cache

from pydantic import Field, SecretStr, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "Safra API"
    environment: str = "production"
    api_v1_prefix: str = "/api/v1"
    geocoding_provider: str = "nominatim"
    geoapify_api_key: SecretStr | None = Field(default=None, repr=False, exclude=True)
    geocoding_base_url: str = ""
    database_url: str
    migration_database_url: str | None = None
    secret_key: str
    cloudinary_cloud_name: str = ""
    cloudinary_api_key: str = ""
    cloudinary_api_secret: str = ""
    cloudinary_secure: bool = True
    cloudinary_upload_folder: str = "safra"
    firebase_service_account_json: str = ""
    google_drive_api_key: SecretStr | None = Field(default=None, repr=False, exclude=True)
    chargily_secret_key: SecretStr | None = Field(default=None, repr=False, exclude=True)
    chargily_pro_monthly_amount_dzd: int | None = Field(default=None, ge=1)
    chargily_pro_yearly_amount_dzd: int | None = Field(default=None, ge=1)
    chargily_return_origin: str = "https://safra-travel-dz.vercel.app"
    chargily_webhook_url: str = ""
    cron_secret: str = ""
    admin_dashboard_api_key: SecretStr | None = Field(default=None, repr=False, exclude=True)
    brevo_api_key: SecretStr | None = Field(default=None, repr=False, exclude=True)
    brevo_sender_email: str = ""
    brevo_sender_name: str = ""
    email_otp_secret: SecretStr | None = Field(default=None, repr=False, exclude=True)
    # Parse and validate these fields in the OTP service so a bad value cannot block app startup.
    email_otp_expiry_minutes: int | str = 10
    email_otp_resend_cooldown_seconds: int | str = 60
    email_otp_max_attempts: int | str = 5
    email_otp_issue_limit_per_hour: int | str = 5
    email_otp_issue_ip_limit_per_hour: int | str = 20
    email_otp_issue_global_limit_per_day: int | str = 300
    email_otp_failure_limit_per_hour: int | str = 5
    email_otp_failure_ip_limit_per_hour: int | str = 30
    password_reset_website_origin: str = ""
    access_token_expire_minutes: int = Field(default=15, ge=1, le=1440)
    refresh_token_expire_days: int = Field(default=30, ge=1, le=365)
    access_token_algorithm: str = "HS256"
    database_pool_size: int = Field(default=5, ge=1, le=20)
    database_max_overflow: int = Field(default=5, ge=0, le=20)

    @field_validator("chargily_pro_monthly_amount_dzd", "chargily_pro_yearly_amount_dzd", mode="before")
    @classmethod
    def blank_chargily_amount_is_unset(cls, value):
        return None if value == "" else value

    model_config = SettingsConfigDict(
        env_file=".env",
        env_prefix="",
        extra="ignore",
    )


@lru_cache
def get_settings() -> Settings:
    return Settings()
