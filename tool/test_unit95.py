import csv
import unittest
from collections import Counter

import unit72
import unit95

class Unit95IndexTest(unittest.TestCase):
    def test_preserves_all_four_part_locators_and_preference_join(self):
        rows = list(csv.DictReader(unit95.build().decode().splitlines(), delimiter="\t"))
        self.assertEqual(len(rows), 3242)
        self.assertEqual(Counter(r["planned_owner"] for r in rows if r["review_status"] == "missing-binding"), {"105": 3})
        self.assertEqual(Counter(r["planned_owner"] for r in rows if r["review_status"] == "partial"), {"104": 3, "110": 3, "109": 1, "106": 3, "105": 8})
        self.assertEqual(len({unit72.key(r) for r in rows}), 3242)
        self.assertEqual(Counter(r["unit75_match"] for r in rows)["exact"], 289)
        self.assertTrue(all(r["behavior_group"] and r["group_locators"] for r in rows))
        owners = {}
        for row in rows:
            self.assertEqual(owners.setdefault(row["behavior_group"], row["planned_owner"]), row["planned_owner"])
        self.assertEqual(owners["deck_picker_call_family:action_model_browser_open"], "109")
        self.assertTrue(all(r["review_status"] and r["limitation"] for r in rows))

    def test_duplicate_menu_ids_group_without_dropping_source_rows(self):
        rows = list(csv.DictReader(unit95.build().decode().splitlines(), delimiter="\t"))
        sync = [r for r in rows if r["kind"] == "menu" and r["identifier"] == "@+id/action_sync"]
        self.assertEqual(len(sync), 2)
        self.assertEqual(len({r["behavior_group"] for r in sync}), 1)
        self.assertEqual({r["group_locators"] for r in sync}, {"5"})
        sync_calls = [r for r in rows if r["identifier"] in {"action_sync", "@+id/action_sync"} and r["source"] in {"AnkiDroid/src/main/res/menu/deck_picker.xml", "AnkiDroid/src/main/res/menu-xlarge/deck_picker.xml", "AnkiDroid/src/main/java/com/ichi2/anki/DeckPicker.kt"}]
        self.assertEqual(len(sync_calls), 5)
        self.assertEqual(len({r["behavior_group"] for r in sync_calls}), 1)
        backup = [r for r in rows if r["identifier"] in {"action_create_backup", "@+id/action_create_backup"} and r["source"] in {"AnkiDroid/src/main/res/menu/deck_picker.xml", "AnkiDroid/src/main/res/menu-xlarge/deck_picker.xml", "AnkiDroid/src/main/java/com/ichi2/anki/DeckPicker.kt"}]
        self.assertGreaterEqual(len(backup), 3)
        self.assertEqual(len({r["behavior_group"] for r in backup}), 1)
        self.assertEqual({r["source"] for r in sync}, {
            "AnkiDroid/src/main/res/menu/deck_picker.xml",
            "AnkiDroid/src/main/res/menu-xlarge/deck_picker.xml",
        })
        regular = {(r["kind"], r["identifier"]) for r in rows if r["source"] == "AnkiDroid/src/main/res/menu/deck_picker.xml"}
        large = {(r["kind"], r["identifier"]) for r in rows if r["source"] == "AnkiDroid/src/main/res/menu-xlarge/deck_picker.xml"}
        for locator in regular & large:
            groups = [r["behavior_group"] for r in rows if (r["kind"], r["identifier"]) == locator and r["source"] in {"AnkiDroid/src/main/res/menu/deck_picker.xml", "AnkiDroid/src/main/res/menu-xlarge/deck_picker.xml"}]
            self.assertEqual(len(set(groups)), 1, locator)
        video_test = next(r for r in rows if r["kind"] == "test-source" and r["identifier"] == "VideoPlayerTest")
        self.assertEqual(video_test["planned_owner"], "96")
        video = next(r for r in rows if r["kind"] == "source" and r["identifier"] == "VideoPlayer")
        self.assertEqual(video["planned_owner"], "111")
        signal = next(r for r in rows if r["identifier"] == "AbstractFlashcardViewer" and r["kind"] == "source")
        self.assertEqual(signal["planned_owner"], "105")
        for name, owner in [("DayRolloverHandler", "97"), ("Fsrs", "97"), ("Scheduler", "97"), ("AcraCrashReporter", "117")]:
            self.assertEqual({r["planned_owner"] for r in rows if r["kind"] == "source" and r["identifier"] == name}, {owner})
        self.assertEqual(sum(r["behavior_group"] == "browser_call_family:action_select_all" for r in rows), 3)
        for action in ("nav_browser", "nav_stats"):
            self.assertEqual(sum(r["behavior_group"] == f"navigation_call_family:{action}" for r in rows), 2)
        self.assertEqual(sum(r["behavior_group"] == "multimedia_call_family:action_crop" for r in rows), 4)
        preview = [r for r in rows if r["identifier"] in {"action_preview_many", "@+id/action_preview_many"}]
        self.assertEqual(len(preview), 7)
        self.assertEqual({r["behavior_group"] for r in preview}, {"browser_call_family:action_preview_many"})
        deletes = [r for r in rows if r["kind"] == "menu" and r["identifier"] == "@+id/action_delete"]
        self.assertEqual(len(deletes), 3)
        self.assertEqual(len({r["behavior_group"] for r in deletes}), 3)
        note_type_delete = next(r for r in deletes if r["source"].endswith("note_types_more_actions.xml"))
        self.assertEqual(note_type_delete["planned_owner"], "109")
        self.assertTrue(all(96 <= int(r["planned_owner"]) <= 119 for r in rows))
        self.assertTrue(all(r["planned_owner"] == "96" for r in rows if r["kind"] == "test-source"))

    def test_repeatable_order_and_content(self):
        self.assertEqual(unit95.build(), unit95.build())

if __name__ == "__main__":
    unittest.main()
