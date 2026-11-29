from unittest.mock import MagicMock

import pytest
from sqlalchemy.exc import OperationalError

from app.core.errors import AppError
from app.db import session as db_session


def test_checkout_retries_transient_disconnect_without_replaying_request(monkeypatch):
    first, second = MagicMock(), MagicMock()
    first.connection.side_effect = OperationalError("connect", {}, Exception("closed"))
    sessions = iter((first, second))
    monkeypatch.setattr(db_session, "SessionLocal", lambda: next(sessions))
    monkeypatch.setattr(db_session.time, "sleep", lambda _: None)
    dependency = db_session.get_db()
    assert next(dependency) is second
    first.close.assert_called_once()
    second.connection.assert_called_once()
    with pytest.raises(StopIteration):
        next(dependency)
    second.close.assert_called_once()


def test_checkout_exhaustion_returns_retryable_service_error(monkeypatch):
    sessions = [MagicMock() for _ in range(3)]
    for session in sessions:
        session.connection.side_effect = OperationalError("connect", {}, Exception("closed"))
    iterator = iter(sessions)
    monkeypatch.setattr(db_session, "SessionLocal", lambda: next(iterator))
    monkeypatch.setattr(db_session.time, "sleep", lambda _: None)
    with pytest.raises(AppError) as error:
        next(db_session.get_db())
    assert error.value.code == "DATABASE_UNAVAILABLE"
    assert error.value.status_code == 503
    for session in sessions:
        session.close.assert_called_once()
