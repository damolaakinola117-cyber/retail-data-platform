from sqlalchemy import text

from src.db import source_engine, connect

engine = source_engine()
try:
    with connect(engine) as conn:
        count = conn.execute(text("select count(*) from shop.customers")).scalar()
        print(f"Source connection OK. shop.customers has {count} rows.")
finally:
    engine.dispose()