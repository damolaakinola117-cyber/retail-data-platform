import sys
from pathlib import Path

from dotenv import load_dotenv
from dbt.cli.main import dbtRunner

HERE = Path(__file__).resolve().parent
PROJECT = str(HERE / "dbt_project")

# dbt reads WAREHOUSE_DB_* from the environment, so load .env first.
load_dotenv(HERE / ".env", override=True)

args = sys.argv[1:]
if args and args[0] not in ("--version", "-h", "--help"):
    args += ["--project-dir", PROJECT, "--profiles-dir", PROJECT]

result = dbtRunner().invoke(args)
sys.exit(0 if result.success else 1)