#!/usr/bin/env python3
"""Build a reproducible Unit 72 locator-level parity evidence view."""
import argparse
import csv
import io
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
INVENTORY = ROOT / "docs/UNIT48_INVENTORY.tsv"
GAPS = ROOT / "docs/UNIT64_GAPS.tsv"
OVERLAY = ROOT / "docs/UNIT71_REVIEWER_COMMAND_OVERLAY.tsv"
OUTPUT = ROOT / "docs/UNIT72_PARITY.tsv"
KEYS = ("kind", "source", "occurrence", "identifier")
FIELDS = (*KEYS, "label", "area", "platforms", "persistence", "related_test",
          "classification", "feature_path", "service_path", "test_path", "anchor", "note", "evidence")


def read(path):
    with path.open(newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def key(row):
    return tuple(row[k] for k in KEYS)


def evidence_keys(row):
    """Expand Unit 64's combined preference header plus destination locator."""
    sources, occurrences = row["source"].split(";"), row["occurrence"].split(";")
    if len(sources) != len(occurrences):
        raise ValueError(f"misaligned multi-location locator: {key(row)}")
    return [(*key(row)[:1], source, occurrence, key(row)[3]) for source, occurrence in zip(sources, occurrences)]


def infer_area(row):
    """Give formerly unclassified source rows a stable module pointer, without claiming implementation."""
    text = re.sub(r"(?<=[a-z0-9])(?=[A-Z])", " ", row["identifier"] + " " + row["source"]).lower()
    tokens = re.findall(r"[a-z0-9]+", text)
    def has(term):
        wanted = re.findall(r"[a-z0-9]+", term)
        return any(tokens[i:i + len(wanted)] == wanted for i in range(len(tokens) - len(wanted) + 1))
    if row["kind"] == "test-source":
        return "test"
    if row["kind"] == "preference":
        if any(has(term) for term in ("search_preference", "pref_advanced", "pref_general", "pref_language", "error_reporting", "analytics", "developer", "hardware_render", "plugins", "thirdparty", "dangerous_js", "external_launch", "directory", "scrolling", "input_tag", "newline_replace", "focus_key", "fixed_port", "template_audio")):
            return "options"
        if has("browser") or has("card_browser"):
            return "browser"
        if has("review") or has("reviewer"):
            return "review"
        if has("deck"):
            return "decks"
    for needles, area in (
        (("review", "viewer", "answer", "cardviewer"), "review"),
        (("browser", "search", "query"), "browser"),
        (("deck", "filtered"), "decks"), (("note", "editor", "field"), "editor"),
        (("template", "styling", "render"), "template"), (("media", "audio", "tts"), "media"),
        (("sync", "collection", "profile"), "sync"), (("backup", "restore"), "backup"),
        (("whiteboard", "mask", "drawing", "paint"), "ink"), (("statistics", "chart", "stats"), "stats"),
        (("remind", "notification"), "reminders"), (("setting", "preference", "pref_"), "options"),
        (("menu", "navigation", "help", "about"), "system"),
    ):
        if any(has(n) for n in needles):
            return area
    # Dynamic routing is an explicit evidence category, not an app module.
    if row["kind"] in {"action-reference", "command", "choice", "import-choice"}:
        return "bindings"
    return "system"


def build(inventory, gaps, overlay):
    if len(inventory) != 3242 or len({key(r) for r in inventory}) != 3242:
        raise ValueError("inventory must contain 3242 unique locators")
    if len(gaps) != 554 or len({key(r) for r in gaps}) != 554:
        raise ValueError("Unit 64 evidence must contain 554 unique locators")
    if len(overlay) != 4 or len({key(r) for r in overlay}) != 4:
        raise ValueError("Unit 71 overlay must contain four unique locators")
    gap_index = {}
    for r in gaps:
        for locator in evidence_keys(r):
            if locator in gap_index:
                raise ValueError(f"duplicate expanded Unit 64 locator: {locator}")
            gap_index[locator] = r
    overlay_index = {key(r): r for r in overlay}
    inventory_keys = {key(r) for r in inventory}
    if not set(gap_index) <= inventory_keys or not set(overlay_index) <= set(gap_index):
        raise ValueError("evidence locator is absent from its required parent inventory")
    rows = []
    for raw in inventory:
        k = key(raw)
        evidence = overlay_index.get(k) or gap_index.get(k)
        row = {name: "-" for name in FIELDS}
        row.update({name: raw.get(name, "-") for name in (*KEYS, "label", "persistence", "related_test")})
        row["platforms"] = ";".join(f"{p}={raw[p]}" for p in ("android", "ios", "linux", "macos", "windows", "web"))
        row["area"] = raw["area"] if raw["area"] != "unmapped" else infer_area(raw)
        row["classification"] = "unverified"
        row["evidence"] = "UNIT48 locator; inferred module pointer" if raw["area"] == "unmapped" else "UNIT48 inventory"
        if evidence:
            row["area"] = (raw["area"] if raw["area"] != "unmapped" else infer_area({**raw, "identifier": evidence["identifier"], "source": evidence["source"]})) if evidence["area"] == "unmapped" else evidence["area"]
            row["classification"] = evidence["classification"]
            row["feature_path"] = evidence.get("feature_path", "-") or "-"
            row["service_path"] = evidence.get("service_path", "-") or "-"
            row["test_path"] = evidence.get("test_path", "-") or "-"
            row["anchor"] = evidence.get("anchor", "-") or "-"
            row["note"] = evidence.get("note", "-") or "-"
            row["persistence"] = evidence.get("persistence", row["persistence"]) or row["persistence"]
            row["evidence"] = "UNIT71 command overlay" if k in overlay_index else "UNIT64 identifier-routed" if evidence["area"] == "unmapped" else "UNIT64 locator evidence"
        rows.append(row)
    out = io.StringIO(newline="")
    writer = csv.DictWriter(out, fieldnames=FIELDS, delimiter="\t", lineterminator="\n", extrasaction="raise")
    writer.writeheader()
    writer.writerows(rows)
    return out.getvalue().encode("utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="fail if generated output differs")
    args = parser.parse_args()
    payload = build(read(INVENTORY), read(GAPS), read(OVERLAY))
    if args.check:
        if not OUTPUT.exists() or OUTPUT.read_bytes() != payload:
            raise SystemExit("stale or missing Unit 72 parity output")
    else:
        OUTPUT.write_bytes(payload)
        print(f"wrote {len(payload.splitlines()) - 1} parity records to {OUTPUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
