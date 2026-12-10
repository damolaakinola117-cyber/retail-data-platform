from sqlalchemy import text

from src.db import connect, source_engine, warehouse_engine
from src.main import TABLES

src_engine = source_engine()
wh_engine = warehouse_engine()
try:
    with connect(src_engine) as s, connect(wh_engine) as w:
        print(f"{'table':<14}{'source':>10}{'staging':>10}")
        for table, *_ in TABLES:
            a = s.execute(text(f"select count(*) from shop.{table}")).scalar()
            b = w.execute(text(f"select count(*) from staging.{table}")).scalar()
            flag = "" if a == b else "   <-- MISMATCH"
            print(f"{table:<14}{a:>10}{b:>10}{flag}")
finally:
    src_engine.dispose()
    wh_engine.dispose()