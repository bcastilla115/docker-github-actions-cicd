"""PostgreSQL connectivity. Credentials are provided at runtime."""
import os

import psycopg
from psycopg.rows import dict_row


def connect():
    return psycopg.connect(
        host=os.getenv("DATABASE_HOST", "db"),
        port=os.getenv("DATABASE_PORT", "5432"),
        dbname=os.getenv("POSTGRES_DB", "it_inventory"),
        user=os.getenv("POSTGRES_USER", "inventory_app"),
        password=os.environ["POSTGRES_PASSWORD"],
        connect_timeout=3,
        row_factory=dict_row,
    )


def check_database():
    with connect() as connection:
        connection.execute("SELECT 1 FROM assets LIMIT 1").fetchone()


def list_assets():
    with connect() as connection:
        return connection.execute(
            "SELECT id, hostname, tipo, estado FROM assets ORDER BY id"
        ).fetchall()
