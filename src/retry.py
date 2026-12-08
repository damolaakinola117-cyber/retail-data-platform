import functools
import time

from sqlalchemy.exc import OperationalError

from src.logger import get_logger

log = get_logger()


def retry(attempts=3, wait_seconds=5, exceptions=(OperationalError,)):
    """Retry a function when it raises one of `exceptions`.

    Waits `wait_seconds` between attempts and re-raises the error
    if the last attempt also fails.
    """

    def decorator(func):
        @functools.wraps(func)
        def wrapper(*args, **kwargs):
            for attempt in range(1, attempts + 1):
                try:
                    return func(*args, **kwargs)
                except exceptions as exc:
                    reason = str(exc).strip().splitlines()[0]
                    if attempt == attempts:
                        log.error(
                            "%s failed after %d attempts: %s",
                            func.__name__, attempts, reason,
                        )
                        raise
                    log.warning(
                        "%s failed (attempt %d of %d): %s. Retrying in %ds",
                        func.__name__, attempt, attempts, reason, wait_seconds,
                    )
                    time.sleep(wait_seconds)

        return wrapper

    return decorator