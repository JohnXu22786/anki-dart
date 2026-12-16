#!/usr/bin/env python3
"""Emit preference occurrences from a pinned AnkiDroid 2.25.3 checkout."""
import csv
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

import unit72


def attr(node, name):
    return next((value for key, value in node.attrib.items()
                 if key.split("}")[-1] == name), "-")


def generate(root):
    main = root / "AnkiDroid/src/main"
    values = {item.get("name"): item.text for path in (main / "res/values").glob("*.xml")
              for item in ET.parse(path).getroot() if item.tag == "string" and item.text}
    prefs = (main / "java/com/ichi2/anki/settings/Prefs.kt").read_text()
    defaults = {key: (kind, default) for kind, key, default in re.findall(
        r'(boolean|int|string)Pref\(\s*R.string\.(\w+),\s*(?:defaultValue\s*=\s*)?(true|false|-?\d+|"[^"]*")\s*[,)]',
        prefs)}
    delegates = {name: kind for kind, name in re.findall(
        r'(boolean|int|string|long)Pref\(\s*R.string\.(\w+)', prefs)}
    rows = unit72.build(*(unit72.read(p) for p in
                          [unit72.INVENTORY, unit72.GAPS, unit72.OVERLAY]))
    keys = set()
    router = (unit72.ROOT / "lib/src/gesture_command_router.dart").read_text()
    enum = router.split("enum ViewerCommand {", 1)[1].split("}", 1)[0]
    bindings = {"binding_" + name for name in re.findall(r"^  ([A-Z_0-9]+),", enum, re.M)}
    for row in csv.DictReader(rows.decode().splitlines(), delimiter="\t"):
        if row["kind"] != "preference":
            continue
        source, ref = row["source"], row["identifier"]
        node = list(ET.parse(root / source).iter())[int(row["occurrence"]) - 1]
        if attr(node, "key") != ref:
            raise ValueError((source, row["occurrence"], ref, attr(node, "key")))
        name = ref.removeprefix("@string/")
        key = values.get(name, ref) if ref.startswith("@string/") else ref
        if ref != "-":
            keys.add(ref)
        kind, default = defaults.get(name, ("unknown", "unknown"))
        layer = timing = "unknown"
        if key in {"cardZoom", "imageZoom", "keepScreenOn", "answerButtonSize", "answerBtnSize"}:
            layer, timing = "device", "display preferences read"
            kind = "boolean" if key == "keepScreenOn" else "int"
        elif key == "showAudioPlayButtons":
            kind, layer, timing = "boolean", "collection", "reviewer preferences read"
        elif key in {"gestures", "gestureCornerTouch", "showAudioPlayButtons",
                     "showAnswerButtons", "hideHardAndEasy", "centerVertically",
                     "answerButtonPosition", "showTopbar", "swipeSensitivity",
                     "doubleTapTimeout"}:
            layer, timing = "device", "reviewer input preferences read"
            kind = ("int" if key in {"swipeSensitivity", "doubleTapTimeout"} else
                    "string" if key == "answerButtonPosition" else "boolean")
        elif key in {"appTheme", "language", "relativeCardBrowserFontSize",
                     "card_browser_show_media_filenames"}:
            layer, timing = "device", "global preferences read"
            kind = {"relativeCardBrowserFontSize": "int",
                    "card_browser_show_media_filenames": "boolean"}.get(key, "string")
        elif key in {"dayOffset", "learnCutoff", "timeLimit"}:
            kind, layer, timing = "int", "collection", "study preferences read"
        elif key in bindings:
            kind, layer, timing = "string", "device", "reviewer bindings load"
        elif key.startswith("binding_whiteboard_"):
            layer, timing = "device (manual board mapping)", "whiteboard key dispatch, no legacy import"
        elif key.startswith("binding_"):
            layer = timing = "unsupported by ViewerCommand reader"
        elif ref == "-":
            layer = timing = "no key"
        if kind == "unknown":
            kind = {"SwitchPreferenceCompat": "boolean", "ListPreference": "string",
                    "EditTextPreference": "string"}.get(node.tag, "unknown")
        widget = node.tag.split(".")[-1]
        legacy, when = "unverified", "unverified"
        # GeneralSettingsFragment, AppearanceSettingsFragment,
        # ReviewerOptionsFragment and BackupLimitsPresenter bypass XML storage.
        if widget in {"PreferenceCategory", "PreferenceScreen", "HeaderPreference",
                      "ExtendedPreferenceCategory", "RelatedSettingsPreference",
                      "HtmlHelpPreference", "SearchPreference", "ControlsTabPreference"}:
            legacy, when = "navigation", "none"
            kind, default = "none", "-"
        elif key in {"showEstimates", "showProgress", "useCurrent",
                   "showAudioPlayButtons", "pastePNG"}:
            legacy, when = "collection", "collection preferences read"
        elif key in {"minutes_between_automatic_backups", "daily_backups_to_keep",
                     "weekly_backups_to_keep", "monthly_backups_to_keep"}:
            kind, legacy, when = "int", "collection", "backup preferences read"
            layer = "native collection (Web uses separate hours and days)"
            timing = "study preferences read"
        elif name in delegates:
            kind = delegates[name]
            legacy, when = "SharedPreferences", "Prefs delegate read"
        elif widget in {"Preference", "TextWidgetPreference"}:
            legacy, when = "action", "on activation"
        elif key in {"dayOffset", "learnCutoff", "timeLimit"}:
            legacy, when = "collection", "scheduler preferences read"
        elif ref != "-" and attr(node, "persistent") != "false":
            legacy, when = "XML preference (inferred)", "unverified"
        if legacy in {"navigation", "action"} and layer == "unknown":
            layer, timing = "no direct value", "not applicable"
        api_type, conversion = {
            "useCurrent": ("AddingDefaultsMode", "0=USE_CURRENT_DECK, 1=DECIDE_BY_NOTE_TYPE"),
            "showAudioPlayButtons": ("boolean", "invert hidePlayAudioButtons"),
            "learnCutoff": ("Duration", "whole minutes to learnAheadSecs"),
            "timeLimit": ("Duration", "whole minutes to timeLimitSecs"),
        }.get(key, (kind, "-"))
        yield (source, row["occurrence"], ref, key, row["area"], node.tag,
               kind, api_type, conversion, attr(node, "defaultValue"), default, legacy, when, layer, timing)
    if len(keys) != 237:
        raise ValueError("Unexpected preference inventory")


if __name__ == "__main__":
    writer = csv.writer(sys.stdout, delimiter="\t", lineterminator="\n")
    writer.writerow("source occurrence ref key module widget valueType legacyApiType conversion xmlDefault prefsDefault legacyStorage legacyRead dartStorage effective".split())
    writer.writerows(generate(Path(sys.argv[1])))
