"""Algeria location lookups through the selected backend provider."""
import http.client
import json
import re
import unicodedata
from functools import lru_cache
from typing import Literal
from urllib.parse import urlencode, urlsplit

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

from app.core.config import get_settings
from app.modules.trips.catalog import wilayas_by_code
from app.modules.trips.schemas import Latitude, Longitude

router = APIRouter(prefix="/locations", tags=["locations"])


class Search(BaseModel):
    query: str = Field(min_length=1, max_length=240)
    language: Literal["en", "fr", "ar"] = "en"


class Reverse(BaseModel):
    latitude: Latitude
    longitude: Longitude
    language: Literal["en", "fr", "ar"] = "en"


def _normalized(name):
    name = unicodedata.normalize("NFKD", name.casefold())
    name = "".join(c for c in name if not unicodedata.combining(c))
    name = re.sub(r"^(wilaya (de |d['’])?|ولاية )| (province|wilaya)$", "", name)
    return "".join(c for c in name if c.isalnum())


def wilaya_code(address):
    if address.get("country_code", "").lower() != "dz":
        return None
    catalog = wilayas_by_code()
    regions = {_normalized(address[key]) for key in ("state", "province") if address.get(key)}
    matches = {code for code, row in catalog.items()
               if any(_normalized(row[key]) in regions for key in ("name", "nameFr", "nameAr"))}
    if "algiers" in regions:
        matches.add("16")
    iso = address.get("ISO3166-2-lvl4", "")
    if iso:
        if not re.fullmatch(r"DZ-\d{2}", iso) or iso[3:] not in catalog:
            return None
        matches.add(iso[3:])
    return matches.pop() if len(matches) == 1 else None


def _place(row):
    if not isinstance(row, dict):
        return None
    try:
        lat, lon = float(row["lat"]), float(row["lon"])
        rank = int(row.get("place_rank", 0))
    except (KeyError, ValueError, TypeError, OverflowError):
        return None
    address = row.get("address") or {}
    if (not isinstance(address, dict) or not all(isinstance(v, str) for v in address.values())
            or not (-90 <= lat <= 90 and -180 <= lon <= 180)
            or address.get("country_code", "").lower() != "dz"):
        return None
    city = next((address[k] for k in ("city", "town", "village", "municipality", "hamlet") if address.get(k)), "")
    label = row.get("display_name", "")
    if not isinstance(label, str):
        return None
    return dict(latitude=lat, longitude=lon, label=label, city=city,
                wilaya_code=wilaya_code(address), zoom=8 if rank <= 12 else 13 if rank <= 18 else 17)


def _geoapify_place(row):
    if not isinstance(row, dict):
        return None
    address = {key: row[key] for key in ("country_code", "state", "city", "town", "village", "municipality")
               if row.get(key) is not None}
    code = row.get("state_code")
    if isinstance(code, str):
        match = re.fullmatch(r"(?:DZ-)?([0-9]{1,2})", code.upper())
        if match:
            address["ISO3166-2-lvl4"] = "DZ-" + match[1].zfill(2)
    kind = row.get("result_type")
    rank = 30 if kind in ("building", "amenity", "street") else 16 if kind in ("city", "suburb", "district") else 8
    place = _place({"lat": row.get("lat"), "lon": row.get("lon"), "address": address,
                    "display_name": row.get("formatted", ""), "place_rank": rank})
    if place:
        place["provider"] = "geoapify"
    return place


def _fetch(provider, base, operation, parameters):
    # Geoapify uses a fixed host. Nominatim uses the configured private endpoint.
    try:
        url = urlsplit(base)
        host = (url.hostname or "").lower().rstrip(".")
        port = url.port
    except ValueError:
        raise HTTPException(503, "Geocoding is unavailable") from None
    if (not host or url.scheme not in ("https", "http") or url.username or url.password or url.query or url.fragment
            or host == "nominatim.openstreetmap.org" or host.endswith(".openstreetmap.org")
            or (url.scheme == "http" and host not in ("localhost", "127.0.0.1", "::1"))):
        raise HTTPException(503, "Geocoding is unavailable")
    connection_type = http.client.HTTPSConnection if url.scheme == "https" else http.client.HTTPConnection
    connection = connection_type(host, port, timeout=4)
    try:
        path = f"{url.path.rstrip('/')}/{operation}?{urlencode(parameters)}"
        if provider == "geoapify":
            key = get_settings().geoapify_api_key
            if not key or not key.get_secret_value().strip():
                raise HTTPException(503, "Geocoding is unavailable")
            path += "&" + urlencode({"apiKey": key.get_secret_value()})
        connection.request("GET", path, headers={"User-Agent": "Safra-LocationPicker/1.0", "Accept": "application/json"})
        response = connection.getresponse()
        if response.status == 404 and operation == "reverse":
            return []
        if provider == "geoapify" and response.status in (402, 429):
            raise HTTPException(429, "Geocoding quota exhausted. Try again later.")
        if response.status != 200:
            raise ValueError()
        data = response.read(128001)
        if len(data) > 128000:
            raise ValueError()
        body = json.loads(data)
        if provider == "geoapify":
            body = body.get("results") if isinstance(body, dict) else None
        elif operation == "reverse":
            body = [body]
        if not isinstance(body, list):
            raise ValueError()
        normalize = _geoapify_place if provider == "geoapify" else _place
        return [p for row in body[:6] if (p := normalize(row)) is not None]
    except (OSError, ValueError, http.client.HTTPException):
        raise HTTPException(503, "Geocoding is unavailable") from None
    finally:
        connection.close()


# Reuse repeated place searches without retaining reverse-lookup coordinates.
_cached_search = lru_cache(maxsize=256)(_fetch)


def _lookup(operation, language, **params):
    fetch = _cached_search if operation == "search" else _fetch
    settings = get_settings()
    provider = settings.geocoding_provider.strip().lower()
    if provider == "geoapify":
        base = "https://api.geoapify.com/v1/geocode"
        arguments = {"format": "json", "lang": language}
        if operation == "search":
            arguments.update(text=params["q"], filter="countrycode:dz", limit=6)
        else:
            arguments.update(lat=params["lat"], lon=params["lon"])
    elif provider == "nominatim":
        base = settings.geocoding_base_url
        arguments = {"format": "jsonv2", "addressdetails": 1, "accept-language": language, **params}
    else:
        raise HTTPException(503, "Geocoding is unavailable")
    return fetch(provider, base, operation, tuple(arguments.items()))


@router.post("/search")
def search(payload: Search):
    query = payload.query.strip()
    return _lookup("search", payload.language, q=query, countrycodes="dz", limit=6) if query else []


@router.post("/reverse")
def reverse(payload: Reverse):
    rows = _lookup("reverse", payload.language, lat=payload.latitude, lon=payload.longitude, zoom=18)
    if not rows:
        return None
    # The upstream feature may be a nearby building or street. Keep the reviewed pin.
    return {**rows[0], "latitude": payload.latitude, "longitude": payload.longitude}
