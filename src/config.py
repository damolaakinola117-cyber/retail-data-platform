import os
from dotenv import load_dotenv

load_dotenv(override=True)


def _db_settings(prefix):
    settings = {
        "host": os.getenv(f"{prefix}_DB_HOST"),
        "port": os.getenv(f"{prefix}_DB_PORT"),
        "name": os.getenv(f"{prefix}_DB_NAME"),
        "user": os.getenv(f"{prefix}_DB_USER"),
        "password": os.getenv(f"{prefix}_DB_PASSWORD"),
    }
    return settings


def require(settings, label):
    """Fail early with a clear message if a setting is missing."""
    missing = [key for key, value in settings.items() if not value]
    if missing:
        raise ValueError(f"Missing {label} settings in .env: {', '.join(missing)}")


SOURCE = _db_settings("SOURCE")
WAREHOUSE = _db_settings("WAREHOUSE")
