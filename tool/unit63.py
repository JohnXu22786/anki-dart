#!/usr/bin/env python3
"""Validate the bounded Unit 63 command overlay against Unit 56's snapshot."""
import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "docs/UNIT56_GAPS.tsv"
OVERLAY = ROOT / "docs/UNIT63_COMMAND_OVERLAY.tsv"
SOURCE = "AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt"
TARGETS = {
    "EDIT", "BURY_NOTE", "PAGE_UP", "PAGE_DOWN", "TAG", "SHOW_HINT",
    "SHOW_ALL_HINTS", "SUSPEND_NOTE", "TOGGLE_FLAG_RED", "TOGGLE_FLAG_ORANGE",
    "TOGGLE_FLAG_GREEN", "TOGGLE_FLAG_BLUE", "TOGGLE_FLAG_PINK",
    "TOGGLE_FLAG_TURQUOISE", "TOGGLE_FLAG_PURPLE", "UNSET_FLAG", "CARD_INFO",
    "PREVIOUS_CARD_INFO", "RECORD_VOICE", "SAVE_VOICE", "REPLAY_VOICE",
    "TOGGLE_WHITEBOARD", "TOGGLE_ERASER", "CLEAR_WHITEBOARD",
    "CHANGE_WHITEBOARD_PEN_COLOR", "TOGGLE_AUTO_ADVANCE",
}


def read(path):
    with path.open(newline="") as handle:
        return list(csv.DictReader(handle, delimiter="\t"))


def validate():
    baseline = read(BASE)
    overlay = read(OVERLAY)
    locators = {(r["kind"], r["source"], r["occurrence"], r["identifier"]): r for r in baseline}
    expected = {k for k, r in locators.items() if r["kind"] == "command" and r["source"] == SOURCE and r["identifier"] in TARGETS}
    actual = {(r["kind"], r["source"], r["occurrence"], r["identifier"]) for r in overlay}
    if actual != expected:
        raise SystemExit(f"overlay locator mismatch: missing={sorted(expected-actual)} extra={sorted(actual-expected)}")
    if len(actual) != len(overlay):
        raise SystemExit("overlay contains duplicate source locators")
    if any(r["classification"] != "wired" or not r["guard_note"] for r in overlay):
        raise SystemExit("overlay needs wired classification and a nonempty guard note per row")
    return len(overlay)


if __name__ == "__main__":
    print(f"Unit 63 command overlay verified: {validate()} ViewerCommand rows")
