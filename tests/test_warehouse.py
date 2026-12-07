from sqlalchemy import text

from src.db import warehouse_engine, connect

engine = warehouse_engine()
try:
    with connect(engine) as conn:
        print("Database:", conn.execute(text("select current_database()")).scalar())
        rows = conn.execute(text(
            "select schema_name from information_schema.schemata "
            "where schema_name in ('staging', 'analytics') order by 1"
        ))
        print("Schemas found:", [r[0] for r in rows])
finally:
    engine.dispose()