import sys
import time
from pathlib import Path

# Lets you run this as "python src/main.py" as well as "python -m src.main"
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from src.db import connect, source_engine, warehouse_engine  # noqa: E402
from src.extract import staging_columns, stream_batches  # noqa: E402
from src.load import truncate, upsert  # noqa: E402
from src.logger import get_logger  # noqa: E402
from src.retry import retry  # noqa: E402

log = get_logger()

BATCH_SIZE = 5000

# (table name, primary key)
TABLES = [
    ("categories", "category_id"),
    ("customers", "customer_id"),
    ("addresses", "address_id"),
    ("products", "product_id"),
    ("orders", "order_id"),
    ("order_items", "order_item_id"),
    ("payments", "payment_id"),
]


@retry(attempts=3, wait_seconds=5)
def full_load(src_engine, wh_engine, table, pk):
    """Replace staging.<table> with a fresh copy of shop.<table>.

    Truncate and insert happen in ONE transaction: if anything fails
    halfway, the old data stays in place.
    """
    columns = staging_columns(wh_engine, table)
    rows_read = rows_loaded = 0
    with connect(src_engine) as src, wh_engine.begin() as wh:
        truncate(wh, table)
        for batch in stream_batches(src, table, columns, BATCH_SIZE):
            rows_read += len(batch)
            rows_loaded += upsert(wh, table, pk, batch)
    return rows_read, rows_loaded


def main():
    log.info("=== Pipeline run started (full load) ===")
    run_start = time.time()
    src_engine = source_engine()
    wh_engine = warehouse_engine()
    failed = []

    try:
        for table, pk in TABLES:
            t0 = time.time()
            try:
                read, loaded = full_load(src_engine, wh_engine, table, pk)
                log.info(
                    "%-12s read=%d loaded=%d (%.1fs)",
                    table, read, loaded, time.time() - t0,
                )
            except Exception as exc:
                log.error("%-12s FAILED: %s", table, str(exc).splitlines()[0])
                failed.append(table)
    finally:
        src_engine.dispose()
        wh_engine.dispose()

    elapsed = time.time() - run_start
    if failed:
        log.error("=== Run finished in %.1fs with FAILURES: %s ===", elapsed, ", ".join(failed))
        return 1
    log.info("=== Run finished in %.1fs: all %d tables loaded ===", elapsed, len(TABLES))
    return 0


if __name__ == "__main__":
    sys.exit(main())