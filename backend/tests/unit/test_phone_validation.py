from types import SimpleNamespace

import pytest

from app.core.errors import AppError
from app.modules.profiles.validation import normalize_phone
from app.modules.reservations.schemas import ParticipantInput
from app.modules.reservations.service import ReservationService


@pytest.mark.parametrize("number", ["0555123456", "0666123456", "0777123456"])
def test_local_mobile_numbers_remain_valid(number):
    assert normalize_phone(number) == "+213" + number[1:]


@pytest.mark.parametrize("number", ["0955123456", "+213955123456", "00213955123456"])
def test_nine_prefix_is_not_accepted_as_an_algerian_contact_number(number):
    with pytest.raises(ValueError):
        normalize_phone(number)


@pytest.mark.parametrize("number", ["0955123456", "+213955123456"])
def test_reservation_phone_questions_reject_nine_prefix(number):
    field = SimpleNamespace(
        field_type="phone", options_json=[], validation_json={}, label="Phone"
    )
    with pytest.raises(AppError) as error:
        ReservationService._validate_value(field, number)
    assert error.value.code == "FORM_VALIDATION_FAILED"


@pytest.mark.parametrize("number", ["0955123456", "+213955123456", "00213955123456"])
def test_reservation_participant_rejects_nine_prefix(number):
    with pytest.raises(ValueError):
        ParticipantInput(full_name="Traveler", phone_e164=number)
