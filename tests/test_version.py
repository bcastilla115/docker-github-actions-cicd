from fastapi.testclient import TestClient

from app.main import app


def test_version(monkeypatch):
    monkeypatch.setenv("APP_VERSION", "1.0.0")
    monkeypatch.setenv("BUILD_SHA", "a" * 40)
    assert TestClient(app).get("/version").json() == {
        "version": "1.0.0", "commit": "a" * 40
    }
