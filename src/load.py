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
def get_watermark(conn, table):
    """Last updated_at successfully loaded for this table (None on first run)."""
    return conn.execute(
        text("select last_updated_at from staging.etl_watermark where table_name = :t"),
        {"t": table},
    ).scalar()


def set_watermark(conn, table, last_updated_at):
    """Save the new watermark. If no new rows arrived, keep the old one."""
    conn.execute(
        text(
            "insert into staging.etl_watermark (table_name, last_updated_at, last_run_at) "
            "values (:t, :ts, now()) "
            "on conflict (table_name) do update set "
            "last_updated_at = coalesce(excluded.last_updated_at, "
            "staging.etl_watermark.last_updated_at), "
            "last_run_at = now()"
        ),
        {"t": table, "ts": last_updated_at},
    )