import logging
from datetime import date
from pathlib import Path

LOG_DIR = Path(__file__).resolve().parent.parent / "logs"


def get_logger(name="pipeline"):
    """Return a logger that writes to the console and to logs/pipeline_<date>.log."""
    logger = logging.getLogger(name)
    if logger.handlers:  # already set up: don't add duplicate handlers
        return logger

    logger.setLevel(logging.INFO)
    logger.propagate = False
    LOG_DIR.mkdir(exist_ok=True)

    formatter = logging.Formatter(
        "%(asctime)s | %(levelname)-7s | %(message)s", "%Y-%m-%d %H:%M:%S"
    )

    log_file = LOG_DIR / f"pipeline_{date.today():%Y-%m-%d}.log"
    file_handler = logging.FileHandler(log_file, encoding="utf-8")
    file_handler.setFormatter(formatter)
    logger.addHandler(file_handler)

    console_handler = logging.StreamHandler()
    console_handler.setFormatter(formatter)
    logger.addHandler(console_handler)

    return logger