from uuid import uuid4

from app.core.security import (
    create_access_token,
    hash_password,
    hash_refresh_token,
    new_refresh_token,
    verify_password,
)
from app.modules.auth.schemas import AgencyRegistration, LoginRequest, TravelerRegistration


def test_password_hash_and_verify() -> None:
    hashed = hash_password("A-strong-test-password-123!")
    assert hashed != "A-strong-test-password-123!"
    assert verify_password("A-strong-test-password-123!", hashed)
    assert not verify_password("incorrect-password", hashed)


def test_refresh_tokens_are_random_and_only_hash_is_stored() -> None:
    first = new_refresh_token()
    second = new_refresh_token()
    assert first != second
    assert len(first) >= 64
    assert hash_refresh_token(first) != first
    assert hash_refresh_token(first) == hash_refresh_token(first)


def test_access_token_has_expected_claims() -> None:
    token = create_access_token(uuid4())
    from app.core.security import decode_access_token

    payload = decode_access_token(token)
    assert "type" not in payload
    assert "status" not in payload
    assert payload["sub"]


def test_auth_schemas_normalize_email_and_validate_agency_phone() -> None:
    traveler = TravelerRegistration(
        email="  USER@Example.COM ",
        password="A-strong-test-password-123!",
        first_name=" Test ",
        last_name="Traveler",
        phone_e164="0555123456",
        date_of_birth="1998-03-12",
        home_wilaya_code="16",
    )
    agency = AgencyRegistration(
        email=" OWNER@Example.COM ", password="A-strong-test-password-123!", agency_name="Agency",
        contact_phone_e164="+213555123456",
    )
    login = LoginRequest(email=" USER@Example.COM ", password="password")
    assert traveler.email == "user@example.com"
    assert agency.email == "owner@example.com"
    assert login.email == "user@example.com"
