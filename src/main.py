import sys
import time
from pathlib import Path

# Lets you run this as "python src/main.py" as well as "python -m src.main"
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from src.db import connect, source_engine, warehouse_engine  # noqa: E402
from src.extract import staging_columns, stream_batches  # noqa: E402
from src.load import get_watermark, set_watermark, truncate, upsert  # noqa: E402
from src.logger import get_logger  # noqa: E402
from src.retry import retry  # noqa: E402

log = get_logger()

BATCH_SIZE = 5000

# (table, primary key, load mode)
TABLES = [
    ("categories", "category_id", "full"),
    ("products", "product_id", "full"),
    ("customers", "customer_id", "incremental"),
    ("addresses", "address_id", "incremental"),
    ("orders", "order_id", "incremental"),
    ("order_items", "order_item_id", "incremental"),
    ("payments", "payment_id", "incremental"),
]


@retry(attempts=3, wait_seconds=5)
def full_load(src_engine, wh_engine, table, pk):
    """Replace staging.<table> with a fresh copy, in one transaction."""
    columns = staging_columns(wh_engine, table)
    rows_read = rows_loaded = 0
    with connect(src_engine) as src, wh_engine.begin() as wh:
        truncate(wh, table)
        for batch in stream_batches(src, table, columns, BATCH_SIZE):
            rows_read += len(batch)
            rows_loaded += upsert(wh, table, pk, batch)
    return rows_read, rows_loaded


@retry(attempts=3, wait_seconds=5)
def incremental_load(src_engine, wh_engine, table, pk):
    """Load only rows changed since the saved watermark.

    The data and the new watermark are saved in ONE transaction, so a
    failed run never moves the watermark past rows that were not loaded.
    """
    columns = staging_columns(wh_engine, table)
    rows_read = rows_loaded = 0
    newest = None
    with connect(src_engine) as src, wh_engine.begin() as wh:
        since = get_watermark(wh, table)
        for batch in stream_batches(src, table, columns, BATCH_SIZE, since=since):
            rows_read += len(batch)
            rows_loaded += upsert(wh, table, pk, batch)
            stamps = [r["updated_at"] for r in batch if r["updated_at"] is not None]
            if stamps and (newest is None or max(stamps) > newest):
                newest = max(stamps)
        set_watermark(wh, table, newest)
    return rows_read, rows_loaded, since


def main(selected):
    known = {t[0] for t in TABLES}
    unknown = [s for s in selected if s not in known]
    if unknown:
        log.error(
            "Unknown table(s): %s. Choose from: %s",
            ", ".join(unknown), ", ".join(sorted(known)),
        )
        return 2

    tables = [t for t in TABLES if not selected or t[0] in selected]
    log.info("=== Pipeline run started: %s ===", ", ".join(t[0] for t in tables))
    run_start = time.time()
    src_engine = source_engine()
    wh_engine = warehouse_engine()
    failed = []

    try:
        for table, pk, mode in tables:
            t0 = time.time()
            try:
                if mode == "full":
                    read, loaded = full_load(src_engine, wh_engine, table, pk)
                    detail = "mode=full"
                else:
                    read, loaded, since = incremental_load(src_engine, wh_engine, table, pk)
                    detail = f"mode=incremental since={since}"
                log.info(
                    "%-12s %s read=%d loaded=%d (%.1fs)",
                    table, detail, read, loaded, time.time() - t0,
                )
            except Exception as exc:
                reason = (str(exc).splitlines() or [repr(exc)])[0]
                log.error("%-12s FAILED: %s", table, reason)
                failed.append(table)
    finally:
        src_engine.dispose()
        wh_engine.dispose()

    elapsed = time.time() - run_start
    if failed:
        log.error("=== Run finished in %.1fs with FAILURES: %s ===", elapsed, ", ".join(failed))
        return 1
    log.info("=== Run finished in %.1fs: %d table(s) loaded ===", elapsed, len(tables))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))