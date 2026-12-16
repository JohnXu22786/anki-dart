#!/usr/bin/env python3
"""Cross-check V10 parity locators and upstream test evidence; never infer parity."""
import argparse
import csv
import hashlib
import io
import sys
from pathlib import Path

import unit95
import unit96
import unit93

FIELDS = ("severity", "check", "locator", "evidence", "next_action")
RESOLVED_LOCATOR_STATUSES = {"policy-reviewed", "excluded"}


def audit(upstream: Path):
    """Return audit rows, checking actual pinned files and Dart route/test paths."""
    try:
        locators = list(csv.DictReader(io.StringIO(unit95.build(upstream).decode()), delimiter="\t"))
        tests = list(csv.DictReader(io.StringIO(unit96.build(upstream).decode()), delimiter="\t"))
    except (OSError, ValueError, KeyError) as exc:
        return [("ERROR", "index-build-failed", str(upstream), str(exc), "restore the pinned checkout or repair the referenced locator/preference join, then regenerate both indexes")]
    result = []
    seen = set()
    root = unit93.ROOT
    for row in locators:
        key = (row["kind"], row["source"], row["occurrence"], row["identifier"])
        if key in seen:
            result.append(("ERROR", "duplicate-locator", ":".join(key), "duplicate four-key locator", "repair Unit 72/93 key generation"))
        seen.add(key)
        source = upstream / row["source"]
        if row["kind"] in {"source", "test-source"} and not source.is_file():
            result.append(("ERROR", "stale-upstream-path", row["source"], "pinned locator target is absent", "correct source inventory and regenerate the index"))
        if row["kind"] == "preference" and not row["occurrence"].isdigit():
            result.append(("ERROR", "preference-identity", row["source"], f"non-numeric occurrence {row['occurrence']}", "restore stable source occurrence identity"))
        if row["kind"] == "test-source":
            dart_test = root / row["module_test_lead"]
            dart_route = root / row["module_lead"]
            result.append(("OPEN", "dart-link-review", row["source"], f"test={row['module_test_lead']} ({dart_test.is_file()}); route={row['module_lead']} ({dart_route.is_file()}, Dart={dart_route.suffix == '.dart'})", "verify that the test asserts this locator's behavior and that the Dart source is the dispatched implementation; add a locator-specific test or document exact host limitation"))
        if row["review_status"] not in RESOLVED_LOCATOR_STATUSES:
            result.append(("OPEN", "locator-gap", ":".join(key), row["limitation"], "trace source and assertion to implementation; record reproduction and host-specific next action"))
    for row in tests:
        src = upstream / row["source"]
        if not src.is_file():
            result.append(("ERROR", "test-source-missing", row["source"], "test evidence target is absent", "update pinned upstream path and regenerate evidence"))
            continue
        digest = hashlib.sha256(src.read_bytes()).hexdigest()
        if digest != row["sha256"]:
            result.append(("ERROR", "test-hash-mismatch", row["source"], "evidence hash differs from source", "rebuild evidence from the pinned source revision"))
        if row["limitations"] != "reviewed upstream intent only":
            result.append(("OPEN", "test-intent-unreviewed", f"{row['source']}:{row['line']}:{row['test']}", row["limitations"], f"inspect the setup/helpers and assertions at {row['source']}:{row['line']}; record the observed behavior, matching shared path/test, and a concrete discrepancy or host/service blocker"))
        else:
            result.append(("OPEN", "test-parity-unverified", f"{row['source']}:{row['line']}:{row['test']}", "upstream intent reviewed; Dart parity remains unverified", f"compare the assertion in {row['source']}:{row['line']} with the shared implementation and a matching Dart regression; record any difference or concrete host blocker"))
    caps = root / "apps/anki/docs/feature-capabilities.md"
    if not caps.is_file():
        result.append(("ERROR", "capability-matrix-missing", str(caps), "V10 host/backend exclusions could not be checked", "restore the feature capability matrix and rerun the audit"))
    else:
        for n, line in enumerate(caps.read_text(encoding="utf-8").splitlines(), 1):
            cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
            if len(cells) > 1 and cells[1] in {"NOT_IMPLEMENTED", "PARTIAL", "REQUIRES_SERVER", "REQUIRES_NATIVE"}:
                result.append(("OPEN", "capability-exclusion", f"apps/anki/docs/feature-capabilities.md:{n}", line.strip(), "verify each stated host/backend boundary against its source and test; preserve its named blocker and owner action"))
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--upstream", type=Path, required=True, help="pinned AnkiDroid checkout root")
    args = parser.parse_args()
    writer = csv.writer(sys.stdout, delimiter="\t", lineterminator="\n")
    writer.writerow(FIELDS)
    rows = audit(args.upstream)
    writer.writerows(rows)
    print(f"# {sum(r[0] == 'ERROR' for r in rows)} errors; {sum(r[0] == 'OPEN' for r in rows)} evidence gaps", file=sys.stderr)
    if any(r[0] == "ERROR" for r in rows):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
