import csv
import unittest
from collections import Counter

import unit72
import unit93


class EvidenceTest(unittest.TestCase):
    def test_stable_join_and_limits(self):
        payload = unit93.build()
        self.assertEqual(payload, unit93.build())
        rows = list(csv.DictReader(payload.decode().splitlines(), delimiter="\t"))
        base = list(csv.DictReader(unit72.build(*(unit72.read(p) for p in
                    (unit72.INVENTORY, unit72.GAPS, unit72.OVERLAY))).decode().splitlines(), delimiter="\t"))
        self.assertEqual(base, [{k: r[k] for k in unit72.FIELDS} for r in rows])
        self.assertEqual(len({unit72.key(r) for r in rows}), 3242)
        self.assertEqual(sum(r["unit75_match"] == "exact" for r in rows), 289)
        self.assertEqual(Counter(r["review_status"] for r in rows
                                 if r["classification"] == "unreachable-from-settings"),
                         {"alternative": 7, "control-entry": 15})
        counts = Counter(r["review_status"] for r in rows)
        self.assertEqual(counts["limited"], 6)
        for action, operation in (("action_grade_now", "_storage.gradeSelectedNow"),
                                  ("action_reschedule_cards", "_storage.setSelectedDueDays")):
            cases = [r for r in rows if r["identifier"].endswith(action)]
            self.assertEqual(len(cases), 4)
            for r in cases:
                self.assertIn(operation, r["review_evidence"])
                self.assertIn("Core and SQLite", r["limitation"])
        self.assertEqual(counts["excluded"], 36)
        self.assertTrue(all(r["limitation"] for r in rows))
        for row in rows:
            if row["review_status"] == "unverified":
                self.assertIn(unit93.OPEN[row["kind"]], row["limitation"])
                self.assertIn(f"@{row['occurrence']} {row['identifier']}", row["limitation"])
        calls = [r for r in rows if r["kind"] == "action-reference" and
                 r["identifier"] == "action_find_replace" and r["source"].endswith("/CardBrowserFragment.kt")]
        self.assertEqual(len(calls), 4)
        self.assertTrue(all("service.replaceSelectedText" in r["review_evidence"] for r in calls))
        sync = [r for r in rows if r["identifier"] == "SyncWorker" and r["kind"] in {"source", "background"}]
        self.assertEqual(len(sync), 2)
        for r in sync:
            self.assertIn("WorkManager", r["limitation"])
            self.assertIn("self_hosted_sync_test.dart", r["review_evidence"])
        workers = [r for r in rows if r["identifier"] in {"SyncWorkerTest", "SyncMediaWorkerTest"}]
        self.assertEqual(len(workers), 2)
        for r in workers:
            self.assertIn("worker assertions unverified", r["limitation"])
            self.assertEqual(r["review_status"], "limited-host")
        backups = [r for r in rows if r["identifier"] in {"BackupManager", "BackupManagerSimpleTest"}]
        self.assertEqual(len(backups), 2)
        for r in backups:
            self.assertIn("getBackups", r["limitation"])
            self.assertIn("native weekly buckets", r["review_evidence"])
        imports = [r for r in rows if r["identifier"] == "DeckPickerImportTest"]
        self.assertEqual(len(imports), 2)
        for r in imports:
            self.assertIn("deck.apkg", r["review_evidence"])
            self.assertIn("delayed startup", r["limitation"])
        reminders = [r for r in rows if r["identifier"] in {"ReviewRemindersDatabase", "ReviewRemindersDatabaseTest"}]
        self.assertEqual(len(reminders), 2)
        for r in reminders:
            self.assertIn("schema v1 data migrates", r["review_evidence"])
        palette = next(r for r in rows if r["identifier"] == "WhiteboardPenColor")
        self.assertIn("tools.updateBrushColor", palette["review_evidence"])
        self.assertIn("session only", palette["limitation"])
        for widget in ("AddNoteWidget", "DeckPickerWidget", "CardAnalysisWidget",
                       "DeckPickerWidgetConfig", "CardAnalysisWidgetConfig"):
            for kind in ("manifest", "source"):
                row = next(r for r in rows if r["kind"] == kind and r["identifier"].split(".")[-1] == widget)
                self.assertEqual(row["review_status"], "limited-host")
                self.assertIn(widget + ("Activity" if widget.endswith("Config") else "Provider"), row["review_evidence"])
        manifest = [r for r in rows if r["kind"] == "manifest"]
        self.assertEqual(len(manifest), 101)
        for name in ("INTERNET", "RECORD_AUDIO"):
            r = next(r for r in manifest if r["identifier"] == "android.permission." + name)
            self.assertEqual(r["review_status"], "manifest-match")
            self.assertIn("runtime grants", r["limitation"])
        searches = [r for r in rows if r["identifier"] in {"CardBrowserSearchViewModel", "CardBrowserSearchViewModelTest"}]
        self.assertEqual(len(searches), 2)
        for r in searches:
            self.assertIn("browser search submits", r["review_evidence"])
            self.assertIn("append spacing", r["limitation"])
        link = next(r for r in rows if r["identifier"] == "CardBrowserDeepLinkTest")
        self.assertIn("browserDeepLinkSearchFromUriString", link["review_evidence"])
        self.assertIn("No Android URI filter", link["limitation"])
        csv_shot = next(r for r in rows if r["identifier"] == "CsvImporterScreenshotTest")
        self.assertIn("large CSV streams", csv_shot["review_evidence"])
        self.assertIn("screenshot", csv_shot["limitation"])
        undo = next(r for r in rows if r["identifier"] == "Undo")
        self.assertIn("controller.undo", undo["review_evidence"])
        advanced = [r for r in rows if r["identifier"] in {"AdvancedSearchFieldsTab", "AdvancedSearchFragment"}]
        self.assertEqual(len(advanced), 3)
        for r in advanced:
            self.assertIn("_insertAdvancedFieldSearch", r["review_evidence"])
        flags = [r for r in rows if r["identifier"] == "action_flag" and r["source"].endswith("/Reviewer.kt")]
        self.assertTrue(flags)
        for r in flags:
            self.assertIn("controller.toggleFlag(flag)", r["review_evidence"])
            self.assertIn("chooser visibility", r["limitation"])
        selector = next(r for r in rows if r["identifier"] == "SelectAdvancedSearchFragment")
        self.assertEqual(selector["review_status"], "surface-only")
        self.assertIn("selector page", selector["limitation"])
        stats = [r for r in rows if r["identifier"].endswith("action_export_stats")]
        self.assertEqual(len(stats), 3)
        for r in stats:
            self.assertIn("_exportReport", r["review_evidence"])
            self.assertIn("host support", r["limitation"])
        select_all = next(r for r in rows if r["identifier"] == "ToggleSelectionState.SELECT_ALL")
        self.assertIn("_selectAllVisibleRows", select_all["review_evidence"])
        self.assertIn("Loaded valid rows", select_all["limitation"])
        device = next(r for r in rows if "/androidTest/" in r["source"] and r["identifier"] == "DeckPickerTest")
        self.assertIn("tablet", device["limitation"])
        for kind in ("test-source"  , "source", "action-reference"):
            status = {r["review_status"] for r in rows if r["kind"] == kind}
            self.assertTrue({"related-case", "surface-only"} <= status)
        for row in rows:
            if row["kind"] == "action-reference" and row["identifier"].startswith("user_action_"):
                self.assertEqual(row["review_status"], "script-restricted")
                self.assertIn("userAction", row["limitation"])
            elif row["kind"] == "action-reference":
                self.assertIn(row["review_status"], {"related-case", "surface-only"})
        for action, anchor in (("action_select_all", "select all selects every row"),
                               ("action_restore_trash", "widget.provider.restoreMediaTrash")):
            matches = [r for r in rows if r["kind"] == "action-reference" and r["identifier"] == action]
            self.assertEqual(len(matches), 2)
            for row in matches:
                self.assertIn(anchor, row["review_evidence"])
        for action, anchor in (("action_restore_default", "_overrides("),
                               ("action_restore_to_default", "_restoreStock(")):
            matched = [r for r in rows if r["kind"] == "action-reference" and r["identifier"] == action]
            self.assertTrue(matched)
            for r in matched:
                self.assertIn(anchor, r["review_evidence"])
        builders = [r for r in rows if r["kind"].endswith("-builder")]
        self.assertEqual(len(builders), 25)
        insert = next(r for r in builders if r["identifier"] == "CardTemplateEditor")
        self.assertIn("_insertField(", insert["review_evidence"])
        self.assertIn("card-template-insert-field", insert["review_evidence"])
        resets = [r for r in rows if r["identifier"].endswith("action_reset_cards_progress")]
        self.assertEqual({r["kind"] for r in resets}, {"menu", "action-reference"})
        for r in resets:
            self.assertIn("BrowserBatchKind.reset", r["review_evidence"])
            self.assertIn("Core provider", r["limitation"])
        rename = next(r for r in rows if r["occurrence"] == "1215.23" and r["identifier"] == "action_deck_rename")
        self.assertIn("provider.renameDeck", rename["review_evidence"])
        for row in rows:
            if row["classification"] == "wired":
                self.assertIn(row["review_status"], {"route-anchor", "control-entry"})
        with self.assertRaises(ValueError):
            unit93.route("card_browser_screen", "nonexistentCallSite()")
        for name in ("BROWSE", "DECK_OPTIONS", "STATISTICS", "RESET_PROGRESS"):
            command = next(r for r in rows if r["kind"] == "command" and r["identifier"] == name)
            self.assertEqual(command["review_status"], "control-entry")

    def test_missing_file_rejected(self):
        with self.assertRaises(ValueError):
            unit93.require_file("apps/anki/test/absent-unit93-test.dart")
