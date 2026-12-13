#!/usr/bin/env python3
"""Run the PostgreSQL analysis files and save each query's output as a CSV.

Splits postgres/analysis_pg.sql (Q1-Q10) and
postgres/analysis_pg_advanced.sql (Q11-Q15) on their `-- Qn.` markers and
runs each chunk through psql in CSV mode, saving results to
postgres/results/pg_qNN.csv. Also runs postgres/verify_pg.sql.

Usage (from the project root):
    python3 postgres/run_pg.py

Requires: psql on PATH and a running PostgreSQL with the `olist` database
loaded (see postgres/load_pg.sh). Override the connection with PSQL, e.g.
    PSQL="psql -U postgres -h localhost" python3 postgres/run_pg.py
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
PG_DIR = PROJECT_DIR / "postgres"
RESULTS_DIR = PG_DIR / "results"
PSQL = os.environ.get("PSQL", "psql -U postgres -d olist -v ON_ERROR_STOP=1").split()

QUERY_MARKER = re.compile(r"^-- (Q\d+)\.", re.MULTILINE)


def split_queries(sql_path: Path):
    """Split a SQL file into (query_id, sql_text) chunks on `-- Qn.` markers."""
    text = sql_path.read_text()
    markers = list(QUERY_MARKER.finditer(text))
    chunks = []
    for i, m in enumerate(markers):
        start = m.start()
        end = markers[i + 1].start() if i + 1 < len(markers) else len(text)
        chunks.append((m.group(1), text[start:end].strip()))
    return chunks


def run_chunk(query_id: str, sql: str) -> str:
    with tempfile.NamedTemporaryFile(
        "w", suffix=".sql", delete=False
    ) as tmp:
        tmp.write(sql)
        tmp_path = tmp.name
    try:
        proc = subprocess.run(
            [*PSQL, "--csv", "-f", tmp_path],
            capture_output=True,
            text=True,
        )
    finally:
        os.unlink(tmp_path)
    if proc.returncode != 0:
        print(f"[{query_id}] FAILED:\n{proc.stderr}", file=sys.stderr)
        sys.exit(1)
    return proc.stdout


def main():
    RESULTS_DIR.mkdir(parents=True, exist_ok=True)
    for sql_file in ["analysis_pg.sql", "analysis_pg_advanced.sql"]:
        for query_id, sql in split_queries(PG_DIR / sql_file):
            out = run_chunk(query_id, sql)
            out_path = RESULTS_DIR / f"pg_{query_id.lower()}.csv"
            out_path.write_text(out)
            rows = max(len(out.strip().splitlines()) - 1, 0)
            print(f"[{query_id}] {rows} rows -> {out_path.name}")

    print("\n== Verification vs SQLite numbers ==")
    proc = subprocess.run(
        [*PSQL, "-f", str(PG_DIR / "verify_pg.sql")],
        capture_output=True,
        text=True,
    )
    print(proc.stdout)
    if proc.returncode != 0:
        print(proc.stderr, file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
