from sqlalchemy import text

from src.db import source_engine, connect

engine = source_engine()
try:
    with connect(engine) as conn:
        print("Database:", conn.execute(text("select current_database()")).scalar())

        print("\nSchemas:")
        schemas = conn.execute(text(
            "select nspname from pg_namespace "
            "where nspname not like 'pg_%' and nspname <> 'information_schema' "
            "order by 1"
        ))
        for row in schemas:
            print(" ", row[0])

        print("\nTables you can see:")
        tables = conn.execute(text(
            "select table_schema, table_name from information_schema.tables "
            "where table_schema not in ('pg_catalog', 'information_schema') "
            "order by 1, 2"
        ))
        for row in tables:
            print(" ", row[0], ".", row[1])
finally:
    engine.dispose()