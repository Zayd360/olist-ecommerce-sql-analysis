#!/usr/bin/env python3
"""Run the 10 queries in analysis.sql against ecommerce.db.
Saves results/q01.csv ... q10.csv and prints a short summary of each."""
import csv, sqlite3
from pathlib import Path

BASE = Path(__file__).resolve().parent
con = sqlite3.connect(BASE / "ecommerce.db")
sql_text = (BASE / "analysis.sql").read_text()

# Split on ';' — no string literal in the file contains one.
stmts = [s.strip() for s in sql_text.split(";") if s.strip()]
queries = [s for s in stmts if "SELECT" in s.upper()]
assert len(queries) == 10, f"expected 10 queries, found {len(queries)}"

for n, q in enumerate(queries, 1):
    cur = con.execute(q)
    cols = [d[0] for d in cur.description]
    rows = cur.fetchall()
    out = BASE / "results" / f"q{n:02d}.csv"
    with open(out, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(cols)
        w.writerows(rows)
    print(f"Q{n:02d}: {len(rows)} rows -> {out.name} | cols: {cols}")
    for r in rows[:3]:
        print("     ", r)
con.close()
print("Done.")
