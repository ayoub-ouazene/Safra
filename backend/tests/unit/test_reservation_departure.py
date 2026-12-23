from datetime import datetime, timedelta, timezone
from types import SimpleNamespace
from unittest.mock import Mock
from uuid import uuid4

import pytest

from app.core.errors import AppError
from app.modules.reservations.service import ReservationService


def test_new_reservation_is_rejected_after_trip_departure():
    db = Mock()
    db.scalar.return_value = SimpleNamespace(
        status="published",
        removed_at=None,
        starts_at=datetime.now(timezone.utc) - timedelta(seconds=1),
    )
    service = ReservationService(db)
    service._idempotent_response = lambda *_: None

    with pytest.raises(AppError) as raised:
        service.submit(uuid4(), uuid4(), SimpleNamespace(idempotency_key=uuid4()))

    assert raised.value.code == "TRIP_STARTED"
    assert raised.value.status_code == 409
