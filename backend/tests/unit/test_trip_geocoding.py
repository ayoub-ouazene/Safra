import json
from urllib.parse import parse_qs, urlsplit

import pytest
from fastapi.testclient import TestClient

from app.core.config import get_settings
from app.main import app
from app.modules.trips import geocoding


@pytest.fixture
def provider(monkeypatch):
    monkeypatch.setenv("GEOCODING_PROVIDER", "nominatim")
    monkeypatch.setenv("GEOCODING_BASE_URL", "https://geo.example.test/nominatim")
    get_settings.cache_clear()
    geocoding._cached_search.cache_clear()
    calls = []
    place = {"lat": "35.37", "lon": "1.32", "display_name": "Gare routière, Tiaret",
             "place_rank": 30, "address": {"country_code": "dz", "town": "Tiaret",
                                          "state": "Wilaya de Tiaret", "ISO3166-2-lvl4": "DZ-14"}}
    reply = {"status": 200, "body": [place]}

    class Connection:
        def __init__(self, host, port, timeout):
            assert host == ("api.geoapify.com" if get_settings().geocoding_provider == "geoapify" else "geo.example.test") and timeout == 4

        def request(self, method, path, headers):
            calls.append((urlsplit(path), headers))

        def getresponse(self):
            return self

        @property
        def status(self):
            return reply["status"]

        def read(self, limit):
            return json.dumps(reply["body"]).encode()[:limit]

        def close(self):
            pass

    monkeypatch.setattr(geocoding.http.client, "HTTPSConnection", Connection)
    yield calls, reply, place
    get_settings.cache_clear()
    geocoding._cached_search.cache_clear()


def test_forward_reverse_language_cache_and_validation(provider):
    calls, reply, place = provider
    with TestClient(app) as client:
        query = {"query": "محطة", "language": "ar"}
        result = client.post("/api/v1/locations/search", json=query)
        assert result.status_code == 200
        expected = {"latitude": 35.37, "longitude": 1.32, "wilaya_code": "14",
                    "city": "Tiaret", "label": place["display_name"], "zoom": 17}
        assert result.json() == [expected]
        assert client.post("/api/v1/locations/search", json=query).json() == [expected]
        assert len(calls) == 1
        url, headers = calls[0]
        assert url.path.endswith("/search") and headers["User-Agent"].startswith("Safra")
        params = parse_qs(url.query)
        assert params["countrycodes"] == ["dz"] and params["q"] == ["محطة"] and params["accept-language"] == ["ar"]
        reply["body"] = place
        body = {"latitude": 35.3704, "longitude": 1.319, "language": "fr"}
        assert client.post("/api/v1/locations/reverse", json=body).json() == {
            **expected, "latitude": body["latitude"], "longitude": body["longitude"]
        }
        params = parse_qs(calls[-1][0].query)
        assert params["lat"] == ["35.3704"] and params["accept-language"] == ["fr"]
        assert client.post("/api/v1/locations/reverse", json={**body, "latitude": 91}).status_code == 422


def test_unknown_ambiguous_empty_and_outage(provider):
    _, reply, place = provider
    with TestClient(app) as client:
        endpoint = "/api/v1/locations/reverse"
        point = {"latitude": 0, "longitude": 0}
        reply.update(status=503)
        assert client.post(endpoint, json=point).status_code == 503
        reply.update(status=200, body={**place, "address": {"country_code": "dz", "state": "Unknown"}})
        row = client.post(endpoint, json=point).json()
        assert row["wilaya_code"] is None and row["city"] == ""
        reply["body"] = {**place, "address": {**place["address"], "state": "Algiers"}}
        assert client.post(endpoint, json={**point, "latitude": 1}).json()["wilaya_code"] is None
        reply["body"] = {"error": "Unable to geocode"}
        assert client.post(endpoint, json={**point, "latitude": 2}).json() is None
        reply["body"] = []
        assert client.post("/api/v1/locations/search", json={"query": "not found"}).json() == []


@pytest.mark.parametrize("base", ["", "https://nominatim.openstreetmap.org/", "https://geo.example.test:bad"])
def test_geocoding_requires_configured_private_provider(monkeypatch, base):
    monkeypatch.setenv("GEOCODING_PROVIDER", "nominatim")
    monkeypatch.setenv("GEOCODING_BASE_URL", base)
    get_settings.cache_clear()
    try:
        with TestClient(app) as client:
            assert client.post("/api/v1/locations/search", json={"query": "Tiaret"}).status_code == 503
    finally:
        get_settings.cache_clear()


def test_geoapify_search_reverse_and_quota(provider, monkeypatch):
    from secrets import token_urlsafe

    calls, reply, _ = provider
    key = token_urlsafe()
    monkeypatch.setenv("GEOCODING_PROVIDER", "geoapify")
    monkeypatch.setenv("GEOAPIFY_API_KEY", key)
    get_settings.cache_clear()
    row = {"lat": 35.37, "lon": 1.32, "formatted": "Gare, Tiaret", "result_type": "amenity",
           "state_code": "14", "state": "Wilaya de Tiaret", "country_code": "dz", "city": "Tiaret"}
    reply["body"] = {"results": [{**row, "country_code": "fr"}, row]}
    with TestClient(app) as client:
        query = {"query": "gare", "language": "fr"}
        search = client.post("/api/v1/locations/search", json=query)
        assert search.json() == [{"latitude": 35.37, "longitude": 1.32, "label": "Gare, Tiaret",
                                  "city": "Tiaret", "wilaya_code": "14", "zoom": 17, "provider": "geoapify"}]
        assert client.post("/api/v1/locations/search", json=query).json() == search.json()
        assert len(calls) == 1
        url = calls[0][0]
        assert url.path == "/v1/geocode/search"
        params = parse_qs(url.query)
        assert params.pop("apiKey") == [key]
        assert params == {"format": ["json"], "lang": ["fr"], "filter": ["countrycode:dz"], "text": ["gare"], "limit": ["6"]}
        point = {"latitude": 35.371, "longitude": 1.321}
        result = client.post("/api/v1/locations/reverse", json=point)
        assert result.json() == {**search.json()[0], **point}
        assert calls[-1][0].path.endswith("/reverse") and parse_qs(calls[-1][0].query)["lat"] == ["35.371"]
        reply["status"] = 429
        exhausted = client.post("/api/v1/locations/reverse", json=point)
        assert exhausted.status_code == 429 and key not in exhausted.text
        monkeypatch.setenv("GEOAPIFY_API_KEY", "")
        get_settings.cache_clear()
        assert client.post("/api/v1/locations/reverse", json=point).status_code == 503
