from sqlalchemy import text


def truncate(conn, table):
    conn.execute(text(f"truncate table staging.{table}"))


def upsert(conn, table, pk, rows):
    """Insert rows, or update them if the primary key already exists.

    Because of ON CONFLICT, running the same load twice never creates
    duplicates.
    """
    if not rows:
        return 0
    columns = list(rows[0].keys())
    col_list = ", ".join(columns)
    placeholders = ", ".join(f":{c}" for c in columns)
    updates = ", ".join(f"{c} = excluded.{c}" for c in columns if c != pk)
    sql = text(
        f"insert into staging.{table} ({col_list}) values ({placeholders}) "
        f"on conflict ({pk}) do update set {updates}, _loaded_at = now()"
    )
    conn.execute(sql, rows)
    return len(rows)