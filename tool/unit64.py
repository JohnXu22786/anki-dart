#!/usr/bin/env python3
"""Build Unit 64 evidence view without conflating enum identifiers."""
import csv
import argparse
import io
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "docs/UNIT56_GAPS.tsv"
OVERLAY = ROOT / "docs/UNIT63_COMMAND_OVERLAY.tsv"
OUTPUT = ROOT / "docs/UNIT64_GAPS.tsv"
KEYS = ("kind", "source", "occurrence", "identifier")

def load(path):
    with path.open(newline="") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def key(row):
    return tuple(row[k] for k in KEYS)


def build(audit, commands):
    rows = load(BASE)
    index = {key(row): row for row in rows}
    if len(index) != 554 or len(rows) != 554:
        raise ValueError("invalid frozen inventory")
    expected = {key(r) for r in rows if r["classification"] == "unverified"}
    if Counter(k[0] for k in expected) != {"menu": 162, "preference": 169}:
        raise ValueError("invalid frozen scope")
    if len(audit) != len(expected) or set(map(key, audit)) != expected:
        raise ValueError("duplicate, missing or unknown audit locator")
    if len(commands) != 26 or len(set(map(key, commands))) != 26:
        raise ValueError("invalid command overlay")
    for row in rows:
        row["anchor"] = "-"
    for item in commands:
        if item["kind"] != "command" or key(item) not in index:
            raise ValueError("unknown command locator")
        index[key(item)].update(classification=item["classification"], note=item["guard_note"])
    for item in audit:
        status = item["classification"]
        if status not in {"partial", "unverified", "missing-binding"} or not item["note"].strip():
            raise ValueError(key(item))
        if status == "partial":
            path, symbol = item["anchor"].split("#")
            if not symbol or symbol not in (ROOT / path).read_text():
                raise ValueError(item["anchor"])
        elif item["anchor"] != "-":
            raise ValueError(key(item))
        index[key(item)].update(item)
    output = io.StringIO()
    writer = csv.DictWriter(output, fieldnames=rows[0].keys(), delimiter="\t", lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return output.getvalue().encode()


AUDIT = ROOT / "docs/UNIT64_AUDIT.tsv"
if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    content = build(load(AUDIT), load(OVERLAY))
    if parser.parse_args().check:
        if OUTPUT.read_bytes() != content:
            raise SystemExit("stale Unit 64 table")
    else:
        OUTPUT.write_bytes(content)
