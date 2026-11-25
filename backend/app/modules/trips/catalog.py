import json
from functools import lru_cache
from pathlib import Path

from app.core.errors import AppError

_REFERENCE_DATA = Path(__file__).resolve().parents[3] / "reference_data"
_WILAYAS_PATH = _REFERENCE_DATA / "wilayas.json"
_CATEGORIES_PATH = _REFERENCE_DATA / "trip_categories.json"


@lru_cache
def wilayas_by_code() -> dict[str, dict[str, object]]:
    payload = json.loads(_WILAYAS_PATH.read_text(encoding="utf-8"))
    entries = payload.get("wilayas", payload) if isinstance(payload, dict) else payload
    entries_by_code = {str(entry["code"]).zfill(2): entry for entry in entries}
    if len(entries_by_code) != 58:
        raise RuntimeError("Backend Wilaya catalog must contain exactly 58 unique codes")
    return entries_by_code


@lru_cache
def categories_by_code() -> dict[str, dict[str, object]]:
    payload = json.loads(_CATEGORIES_PATH.read_text(encoding="utf-8-sig"))
    categories = {str(row["code"]): row for row in payload["categories"]}
    if "others" not in categories:
        raise RuntimeError("Trip-category catalog must contain the others fallback")
    return categories


def validate_category(code: str) -> str:
    normalized = code.strip().lower()
    if normalized not in categories_by_code():
        raise AppError("INVALID_TRIP_CATEGORY", "The specified trip category is not supported.")
    return normalized


def validate_wilaya(code: str) -> str:
    normalized = str(code).zfill(2)
    if normalized not in wilayas_by_code():
        raise AppError("INVALID_WILAYA", "The specified Wilaya code is not in the approved catalog.")
    return normalized


def validate_upload_policy(mime_type: str, size_bytes: int, file_count: int, total_bytes: int) -> None:
    supported_mime_types = {"application/pdf", "image/jpeg", "image/png", "image/webp"}
    normalized_mime = mime_type.lower().split(";", 1)[0].strip()
    if normalized_mime not in supported_mime_types:
        raise AppError("FILE_TYPE_NOT_ALLOWED", "This file type is not supported.")
    if size_bytes <= 0 or size_bytes > 10 * 1024 * 1024:
        raise AppError("FILE_TOO_LARGE", "Each file must be no larger than 10 MB.")
    if file_count < 1 or file_count > 5:
        raise AppError("FILE_COUNT_EXCEEDED", "An answer may contain at most 5 files.")
    if total_bytes > 30 * 1024 * 1024:
        raise AppError("RESERVATION_UPLOAD_LIMIT_EXCEEDED", "A reservation may include at most 30 MB of files.")
