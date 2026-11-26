from fastapi.testclient import TestClient
from pydantic import BaseModel

from app.core.errors import AppError
from app.main import app

client = TestClient(app)


class Payload(BaseModel):
    quantity: int


def test_health_check() -> None:
    response = client.get("/api/v1/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}
    assert response.headers["X-Request-ID"]


def test_api_routes_use_configured_v1_prefix() -> None:
    schema = client.get("/openapi.json").json()
    assert "/api/v1/health" in schema["paths"]
    assert schema["info"]["title"] == "Safra API"
    assert schema["info"]["version"] == "0.1.0"


def test_app_error_handler_returns_common_envelope() -> None:
    @app.get("/api/v1/__test_error", include_in_schema=False)
    def test_error_route() -> None:
        raise AppError("TEST_ERROR", "A test error", status_code=409)

    response = client.get("/api/v1/__test_error")
    assert response.status_code == 409
    assert response.json()["error"]["code"] == "TEST_ERROR"
    assert response.json()["error"]["message"] == "A test error"
    assert response.json()["error"]["request_id"] == response.headers["X-Request-ID"]
    app.router.routes[:] = [route for route in app.router.routes if getattr(route, "path", None) != "/api/v1/__test_error"]


def test_validation_error_uses_common_envelope() -> None:
    @app.post("/api/v1/__test_validation", include_in_schema=False)
    def test_validation_route(payload: Payload) -> dict[str, int]:
        return {"quantity": payload.quantity}

    response = client.post("/api/v1/__test_validation", json={"quantity": "not-an-int"})
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "REQUEST_VALIDATION_FAILED"
    assert response.json()["error"]["request_id"] == response.headers["X-Request-ID"]
    app.router.routes[:] = [route for route in app.router.routes if getattr(route, "path", None) != "/api/v1/__test_validation"]

