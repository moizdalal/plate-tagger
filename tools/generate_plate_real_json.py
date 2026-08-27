#!/usr/bin/env python3
"""Regenerate plate_real.json from jonkeegan/us-license-plates CSV (project root)."""
import csv
import json
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "plate_real.json"
CSV_URL = "https://raw.githubusercontent.com/jonkeegan/us-license-plates/main/us-license-plates.csv"


def main() -> None:
    with urllib.request.urlopen(CSV_URL, timeout=120) as r:
        text = r.read().decode("utf-8")
    reader = csv.DictReader(text.splitlines())
    rows = []
    for row in reader:
        rows.append(
            {
                "state": row["state"].strip(),
                "plate_title": row["plate_title"].strip(),
                "plate_img": row["plate_img"].strip(),
            }
        )
    OUT.write_text(json.dumps(rows, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Wrote {len(rows)} records to {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
