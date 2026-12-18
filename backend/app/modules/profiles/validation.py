import re
from datetime import date, datetime, timedelta, timezone
from typing import Annotated

from pydantic import AfterValidator, BeforeValidator, StringConstraints

from app.modules.trips.catalog import wilayas_by_code


def normalize_phone(value: str) -> str:
    number = re.sub(r"[ ()\-]", "", value.strip())
    if number.startswith("00213"):
        number = "+" + number[2:]
    elif number.startswith("0"):
        number = "+213" + number[1:]
    if not re.fullmatch(r"\+213(?:[1-4][0-9]{7}|[5-79][0-9]{8})", number):
        raise ValueError("Enter a valid Algerian phone number")
    return number


def validate_wilaya(code: str) -> str:
    if code not in wilayas_by_code():
        raise ValueError("Choose a wilaya from the residence catalog")
    return code


def algeria_today() -> date:
    return datetime.now(timezone(timedelta(hours=1))).date()


def validate_birth_date(value: date) -> date:
    if value > algeria_today():
        raise ValueError("Date of birth cannot be in the future")
    return value


def calendar_date_input(value):
    if isinstance(value, str) and re.fullmatch(r"[0-9]{4}-[0-9]{2}-[0-9]{2}", value):
        return value
    if type(value) is date:
        return value
    raise ValueError("Use a calendar date in YYYY-MM-DD format")


def validate_name(value: str) -> str:
    if not any(ch.isalpha() for ch in value):
        raise ValueError("Name must contain a letter")
    return value


ProfileName = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=1, max_length=160),
    AfterValidator(validate_name),
]
AlgerianPhone = Annotated[str, AfterValidator(normalize_phone)]
ResidenceWilaya = Annotated[str, AfterValidator(validate_wilaya)]
BirthDate = Annotated[
    date, BeforeValidator(calendar_date_input), AfterValidator(validate_birth_date)
]
