import os
from pathlib import Path

import pytest

from app import database


@pytest.fixture(scope="session")
def real_database():
    if os.getenv("RUN_DB_TESTS") != "1":
        pytest.skip("Start PostgreSQL and set RUN_DB_TESTS=1 to run integration tests")
    sql = (Path(__file__).parents[1] / "db" / "init.sql").read_text(encoding="utf-8")
    with database.connect() as connection:
        connection.execute(sql)
