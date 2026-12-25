"""Read-only demo API; business logic is intentionally small."""
import logging
import os
from pathlib import Path

import psycopg
from fastapi import FastAPI, HTTPException
from fastapi.responses import HTMLResponse, JSONResponse

from app import database
from app.models import Asset

app = FastAPI(title="IT Asset Inventory")
logger = logging.getLogger(__name__)
INDEX = Path(__file__).parent / "static" / "index.html"


@app.get("/", response_class=HTMLResponse)
def index():
    return INDEX.read_text(encoding="utf-8")


@app.get("/health")
def health():
    try:
        database.check_database()
    except (psycopg.Error, KeyError):
        logger.warning("Database unavailable")
        return JSONResponse(status_code=503, content={"status": "unhealthy"})
    return {"status": "healthy"}


@app.get("/assets", response_model=list[Asset])
def assets():
    try:
        return database.list_assets()
    except (psycopg.Error, KeyError) as error:
        logger.warning("Database unavailable")
        raise HTTPException(status_code=503, detail="Database unavailable") from error


@app.get("/version")
def version():
    return {
        "version": os.getenv("APP_VERSION", "dev"),
        "commit": os.getenv("BUILD_SHA", "local"),
    }
