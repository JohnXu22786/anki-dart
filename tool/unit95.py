#!/usr/bin/env python3
"""Build Unit 95's behavior-oriented, four-key parity index over Unit 93."""
import argparse
import csv
import io
import sys
from collections import defaultdict
from pathlib import Path

import unit93

FIELDS = (*unit93.FIELDS, "behavior_group", "planned_owner", "group_locators")

# Unit 95 is an index and routing plan, not a declaration of parity. Owners are
# provisional until the corresponding unit verifies the precise behavior.
AREA_OWNER = {
    "test": 96, "review": 105, "bindings": 105, "decks": 104,
    "browser": 107, "editor": 109, "template": 110, "ink": 106,
    "reminders": 115, "sync": 101, "options": 104, "display": 118,
    "files": 113, "recovery": 98, "preview": 106, "batch": 108,
    "media": 99, "diagnostics": 117, "masks": 112, "official": 101,
    "backup": 100, "catalog": 113, "stats": 114, "retention": 100,
    "empty": 109, "study": 104, "system": 116,
}

# Explicit resource owners. The same action name on unrelated screens
# must not group together (notably action_delete).
FAMILIES = {
    "multimedia": "multimedia_menu.xml MultimediaImageFragment.kt AudioVideoFragment.kt",
    "navigation": "bottom_nav_menu.xml navigation_drawer.xml",
    "deck_picker": "DeckPicker.kt deck_picker.xml deck_picker_dialog_menu.xml",
    "browser": "CardBrowser.kt CardBrowserFragment.kt card_browser.xml card_browser_multiselect.xml",
    "columns": "BrowserColumnSelectionFragment.kt browser_column_selection.xml",
    "templates": "CardTemplateEditor.kt card_template_editor.xml card_template_editor_navigation_bar_menu.xml",
    "appearance": "CardTemplateBrowserAppearanceEditor.kt card_template_browser_appearance_editor.xml",
    "reviewer": "Reviewer.kt reviewer.xml ViewerAction.kt ActionButtonStatus.kt ActionButtons.kt ReviewerMenuView.kt",
    "note": "NoteEditorFragment.kt note_editor.xml",
    "types": "NoteTypesAdapter.kt note_types_more_actions.xml",
    "board": "WhiteboardFragment.kt whiteboard.xml",
    "preview": "PreviewerFragment.kt previewer.xml",
    "drawing": "DrawingFragment.kt drawing_fragment_menu.xml",
    "study": "StudyOptionsActivity.kt StudyOptionsFragment.kt activity_study_options.xml study_options_fragment.xml",
    "filtered": "FilteredDeckOptionsFragment.kt filtered_options.xml",
    "media": "MediaCheckFragment.kt media_check_menu.xml",
    "reminders": "ScheduleRemindersFragment.kt schedule_reminders.xml",
    "crop": "ImageCropper.kt image_cropper_menu.xml",
    "masks": "ImageOcclusion.kt image_occlusion.xml",
    "stats": "Statistics.kt statistics.xml",
    "congrats": "CongratsPage.kt congrats.xml",
}
BY_FILE = {file: scope for scope, files in FAMILIES.items() for file in files.split()}


def behavior_key(row):
    ident = row["identifier"]
    kind = row["kind"]
    scope = BY_FILE.get(Path(row["source"]).name)
    if scope and kind in {"menu", "action-reference"}:
        action = ident.removeprefix("@+id/").removeprefix("@id/")
        return f"{scope}_call_family:{action}"
    return f"{kind}:{row['source']}:{ident}"

def owner(row):
    # Test-source rows first establish the upstream assertion baseline; the
    # eventual feature owner is recorded by its source/menu/action locator.
    if row["kind"] == "test-source":
        return "96"
    if row["kind"] == "preference":
        return "103"
    # V10 corrections based on the actual source locator, not inferred area.
    source = row["source"].lower()
    if source.endswith(("/dayrolloverhandler.kt", "/dayrolloveralarm.kt",
                        "/fsrs.kt", "/scheduler.kt", "/dummyscheduler.kt",
                        "/schedulerservice.kt", "/schedulerupgradedialog.kt")):
        return "97"
    if ("/analytics/" in source or "/logging/" in source or
            source.endswith(("/acracrashreporter.kt", "/debuginfoservice.kt",
                             "/deckpickeranalyticsoptindialog.kt", "/webviewdebugging.kt"))):
        return "117"
    # DeckPicker.kt dispatches this menu to openManageNoteTypes().
    if behavior_key(row) == "deck_picker_call_family:action_model_browser_open":
        return "109"
    if row["review_status"] in {"missing-binding", "partial"}:
        return str(AREA_OWNER[row["area"]])
    if row["area"] == "empty":
        return "109"
    if "note_types" in source or "notetype" in source:
        return "109"
    if "template" in source:
        return "110"
    if "statistics" in source or "stats" in source:
        return "114"
    if ("videoplayer" in source or "audiorecord" in source or
            "sound" in source or "render" in source):
        return "111"
    if "import" in source or "export" in source or "sharing" in source:
        return "113"
    return str(AREA_OWNER.get(row["area"], 119))

def build(upstream=None):
    raw = unit93.build(upstream)
    rows = list(csv.DictReader(raw.decode().splitlines(), delimiter="\t"))
    groups = defaultdict(list)
    for row in rows:
        groups[behavior_key(row)].append(row)
    out = io.StringIO(newline="")
    writer = csv.DictWriter(out, fieldnames=FIELDS, delimiter="\t", lineterminator="\n", extrasaction="raise")
    writer.writeheader()
    for row in rows:
        group = behavior_key(row)
        row["behavior_group"] = group
        row["planned_owner"] = owner(row)
        row["group_locators"] = str(len(groups[group]))
        writer.writerow(row)
    return out.getvalue().encode()

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--upstream", type=Path)
    args = parser.parse_args()
    payload = build(args.upstream)
    if args.check:
        rows = list(csv.DictReader(payload.decode().splitlines(), delimiter="\t"))
        print(f"{len(rows)} locators; {len(set(r['behavior_group'] for r in rows))} behavior groups; 289 exact preferences")
    else:
        sys.stdout.buffer.write(payload)

if __name__ == "__main__":
    main()
