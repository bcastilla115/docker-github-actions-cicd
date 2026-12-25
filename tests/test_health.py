import psycopg
import pytest
from fastapi.testclient import TestClient

from app import database
from app.main import app

client = TestClient(app)


def test_healthy(monkeypatch):
    monkeypatch.setattr(database, "check_database", lambda: None)
    assert client.get("/health").json() == {"status": "healthy"}


def test_unhealthy(monkeypatch):
    def fail():
        raise psycopg.OperationalError("unavailable")

    monkeypatch.setattr(database, "check_database", fail)
    response = client.get("/health")
    assert response.status_code == 503
    assert response.json() == {"status": "unhealthy"}


@pytest.mark.integration
def test_database_health(real_database):
    assert client.get("/health").status_code == 200
