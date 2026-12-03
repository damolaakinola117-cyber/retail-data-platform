from contextlib import contextmanager

from sqlalchemy import create_engine
from sqlalchemy.engine import URL

from src.config import SOURCE, WAREHOUSE, require


def _make_engine(settings, **kwargs):
    url = URL.create(
        drivername="postgresql+psycopg2",
        username=settings["user"],
        password=settings["password"],
        host=settings["host"],
        port=int(settings["port"]),
        database=settings["name"],
    )
    return create_engine(url, pool_pre_ping=True, **kwargs)


def source_engine():
    require(SOURCE, "source")
    return _make_engine(SOURCE, connect_args={"sslmode": "require"})


def warehouse_engine():
    require(WAREHOUSE, "warehouse")
    return _make_engine(WAREHOUSE)


@contextmanager
def connect(engine):
    """Open a connection and always close it, even if an error happens."""
    conn = engine.connect()
    try:
        yield conn
    finally:
        conn.close()
        