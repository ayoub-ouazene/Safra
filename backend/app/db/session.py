from collections.abc import Generator
import time

from sqlalchemy import create_engine
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session, sessionmaker

from app.core.config import get_settings
from app.core.errors import AppError

settings = get_settings()
engine = create_engine(
    settings.database_url,
    pool_pre_ping=True,
    pool_size=settings.database_pool_size,
    max_overflow=settings.database_max_overflow,
)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


def get_db() -> Generator[Session, None, None]:
    # Checkout before yielding so only connection setup is retried, never a write.
    for attempt in range(3):
        session = SessionLocal()
        try:
            session.connection()
            break
        except OperationalError as exc:
            session.close()
            if attempt == 2:
                raise AppError(
                    "DATABASE_UNAVAILABLE", "The data service is temporarily unavailable. Please retry.",
                    status_code=503,
                ) from exc
            time.sleep(0.15 * (attempt + 1))
    try:
        yield session
    finally:
        session.close()
