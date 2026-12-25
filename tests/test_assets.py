import psycopg
import pytest
from fastapi.testclient import TestClient

from app import database
from app.main import app

client = TestClient(app)


def test_assets(monkeypatch):
    expected = [{"id": 1, "hostname": "SRV-DEMO", "tipo": "Server", "estado": "Operational"}]
    monkeypatch.setattr(database, "list_assets", lambda: expected)
    response = client.get("/assets")
    assert response.status_code == 200
    assert response.json() == expected


def test_database_error(monkeypatch):
    def fail():
        raise psycopg.OperationalError("not connected")

    monkeypatch.setattr(database, "list_assets", fail)
    assert client.get("/assets").status_code == 503


def test_home():
    response = client.get("/")
    assert response.status_code == 200
    assert "IT Asset Inventory" in response.text


@pytest.mark.integration
def test_real_assets(real_database):
    response = client.get("/assets")
    assert response.status_code == 200
    assert "SRV-APP-01" in {asset["hostname"] for asset in response.json()}
