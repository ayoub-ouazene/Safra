import pytest

from app.core.errors import AppError
from app.modules.trips import catalog


def test_backend_wilaya_catalog_has_fifty_eight_entries() -> None:
    assert len(catalog.wilayas_by_code()) == 58
    assert catalog.validate_wilaya("1") == "01"


def test_trip_category_catalog_contains_approved_codes_and_others() -> None:
    assert set(catalog.categories_by_code()) == {
        "sahara", "hiking", "camping", "cultural", "beach", "family", "school", "others",
    }
    assert catalog.validate_category(" OTHERS ") == "others"


def test_trip_category_rejects_unknown_code() -> None:
    with pytest.raises(AppError) as error:
        catalog.validate_category("marketplace")
    assert error.value.code == "INVALID_TRIP_CATEGORY"


def test_upload_limits_are_enforced() -> None:
    catalog.validate_upload_policy("application/pdf", 1024, 1, 1024)
    with pytest.raises(AppError) as file_size:
        catalog.validate_upload_policy("application/pdf", 10 * 1024 * 1024 + 1, 1, 1)
    assert file_size.value.code == "FILE_TOO_LARGE"
    with pytest.raises(AppError) as file_count:
        catalog.validate_upload_policy("image/png", 1, 6, 6)
    assert file_count.value.code == "FILE_COUNT_EXCEEDED"
    with pytest.raises(AppError) as total_size:
        catalog.validate_upload_policy("image/webp", 1, 1, 30 * 1024 * 1024 + 1)
    assert total_size.value.code == "RESERVATION_UPLOAD_LIMIT_EXCEEDED"

