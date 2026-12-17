import pytest


@pytest.fixture(autouse=True)
def isolate_firebase_dispatch(monkeypatch):
    # TestClient executes background jobs, which otherwise use the real outbox
    # even when the request's database dependency is overridden with SQLite.
    from app.modules.notifications import push_delivery

    monkeypatch.setattr(push_delivery, "_firebase_app", lambda: None)
