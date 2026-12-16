#!/usr/bin/env python3
"""Build a traceable, occurrence-preserving disposition ledger from Unit 119."""

import argparse
import csv
import hashlib
import io
import sys
from collections import Counter
from pathlib import Path

import audit_unit119
import unit95
import unit96

FIELDS = ("row_id", "severity", "check", "locator", "evidence", "next_action",
          "owner", "status", "group", "occurrence", "source", "method", "setup", "action", "assertions")



def _owner(check, locator, evidence, action):
    """Route by concrete audit topic; uncertain rows stay with cross-cutting review."""
    # Routing hints only. Generic instructions and module leads are not proof.
    subject = locator
    if check == "capability-exclusion":
        subject = evidence.strip("| ").split("|")[0]
    text = subject.lower().replace("_", " ")
    rules = (
        ("133", ("notification", "reminder", "widget", "shortcut")),
        ("126", ("deeplink", "deep link", "intent", "sharetarget")),
        ("127", ("import", "export", "apkg", "colpkg", "shared deck")),
        ("128", ("ankiweb", "self-hosted", "sync", "requires server")),
        ("132", ("statistic", "chart", "stats")),
        ("130", ("noteeditor", "note editing", "template", "clipboard")),
        ("129", ("preference", "settings")),
        ("131", ("reviewer", "whiteboard", "audioplayer", "tts")),
        ("122", ("media", "audio", "video", "image", "mask", "crop")),
        ("123", ("backup", "restore", "snapshot", "recovery")),
        ("124", ("scheduler", "schedule", "due", "filtered")),
        ("125", ("deck", "browser", "search", "menu")),
        ("126", ("share", "external", "send")),
        ("127", ("import", "export", "package", "csv", "tsv")),
        ("128", ("sync", "offline", "network", "auth", "requires server")),
        ("129", ("setting", "preference", "migration")),
        ("130", ("editor", "template", "field", "clipboard")),
        ("131", ("reviewer", "gesture", "whiteboard", "permission", "script")),
        ("132", ("statistic", "chart", "learning day")),
        ("133", ("notification", "reminder", "widget", "shortcut")),
        ("134", ("locale", "translation", "accessibility", "rtl", "font")),
    )
    for unit, terms in rules:
        if any(term in text for term in terms):
            return unit
    return "135"


def build(upstream: Path):
    """Return TSV bytes; identical source audit rows remain distinct occurrences."""
    raw = audit_unit119.audit(upstream)
    seen = set()
    methods = {}
    if any(r[1] in {"test-intent-unreviewed", "test-parity-unverified"} for r in raw):
        for item in csv.DictReader(io.StringIO(unit96.build(upstream).decode()), delimiter="\t"):
            key = ":".join(item[k] for k in ("source", "line", "test"))
            methods.setdefault(key, []).append(item)
    occurrences = Counter()
    rows = []
    for severity, check, locator, evidence, action in raw:
        key = (check, locator)
        occurrences[key] += 1
        occurrence = occurrences[key]
        owner = _owner(check, locator, evidence, action)
        # Reuse the indexed call families for related menu/action references.
        # Method assertions retain line and name. File leads share the file group.
        group_key = locator
        source = locator
        method = {}
        if check in {"test-intent-unreviewed", "test-parity-unverified"}:
            matches = methods.get(locator, [])
            if len(matches) < occurrence:
                raise ValueError(f"unmatched upstream method: {locator}")
            method = matches[occurrence - 1]
            source = method["source"]
            group_key += "\0" + method["assertions"]
        if check == "locator-gap":
            kind, source, _, identifier = locator.split(":", 3)
            group_key = unit95.behavior_key(
                {"kind": kind, "source": source, "identifier": identifier}
            )
            if kind == "test-source":
                group_key = source
        group = hashlib.sha256(group_key.encode()).hexdigest()[:16]
        identity = "\0".join((check, locator, str(occurrence)))
        row_id = hashlib.sha256(identity.encode()).hexdigest()[:20]
        if row_id in seen:
            raise ValueError(f"duplicate row identifier: {row_id}")
        seen.add(row_id)
        status = "未测"
        if severity == "ERROR":
            status = "差异"
        elif check == "capability-exclusion":
            cells = [cell.strip() for cell in evidence.strip("| ").split("|")]
            status = "受限"
            if len(cells) > 1 and cells[1] == "NOT_IMPLEMENTED":
                status = "排除" if cells[0] == "AnkiWeb account and sync" else "差异"
        rows.append((row_id, severity, check, locator, evidence, action, owner, status, group, str(occurrence),
                     source, method.get("test", ""), method.get("setup", ""),
                     method.get("action", ""), method.get("assertions", "")))

    out = io.StringIO(newline="")
    writer = csv.writer(out, delimiter="\t", lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)
    return out.getvalue().encode()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--upstream", type=Path, required=True, help="pinned AnkiDroid checkout root")
    args = parser.parse_args()
    try:
        payload = build(args.upstream)
    except (OSError, ValueError, KeyError) as exc:
        print(f"unit121: unable to build ledger: {exc}", file=sys.stderr)
        raise SystemExit(2)
    sys.stdout.buffer.write(payload)
    rows = list(csv.DictReader(io.StringIO(payload.decode()), delimiter="\t"))
    if any(row["severity"] == "ERROR" for row in rows):
        raise SystemExit(1)
    print(f"{len(rows)} rows; {len({r['group'] for r in rows})} groups; {len({r['row_id'] for r in rows})} unique ids", file=sys.stderr)


if __name__ == "__main__":
    main()
