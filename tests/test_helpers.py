from src.logger import get_logger
from src.retry import retry

log = get_logger()
calls = {"n": 0}


@retry(attempts=3, wait_seconds=1, exceptions=(ConnectionError,))
def flaky():
    """Fails twice, then succeeds."""
    calls["n"] += 1
    if calls["n"] < 3:
        raise ConnectionError("simulated dropped connection")
    return "ok"


@retry(attempts=2, wait_seconds=1, exceptions=(ConnectionError,))
def always_fails():
    raise ConnectionError("simulated outage")


log.info("Helper test started")
print("flaky() returned", flaky(), "after", calls["n"], "attempts")

try:
    always_fails()
except ConnectionError:
    log.info("always_fails() gave up as expected")