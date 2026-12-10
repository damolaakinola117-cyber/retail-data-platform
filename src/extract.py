from sqlalchemy import inspect, text


def staging_columns(wh_engine, table):
    """Column names of staging.<table>, without the _loaded_at audit column."""
    columns = [
        c["name"]
        for c in inspect(wh_engine).get_columns(table, schema="staging")
        if c["name"] != "_loaded_at"
    ]
    if not columns:
        raise ValueError(
            f"staging.{table} not found. Run sql/warehouse_ddl.sql first."
        )
    return columns


def stream_batches(src_conn, table, columns, batch_size=5000, since=None):
    """Yield lists of row dicts from shop.<table>, batch_size rows at a time.

    The source uses a server-side cursor (stream_results), so the whole
    table is never held in memory. `since` is used by incremental loads.
    """
    query = f"select {', '.join(columns)} from shop.{table}"
    params = {}
    if since is not None:
        query += " where updated_at >= :since"
        params["since"] = since

    stmt = text(query).execution_options(stream_results=True)
    result = src_conn.execute(stmt, params)
    rows = result.mappings()
    while True:
        batch = rows.fetchmany(batch_size)
        if not batch:
            break
        yield [dict(r) for r in batch]