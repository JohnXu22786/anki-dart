import csv
import io
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import unit121


class Unit121Test(unittest.TestCase):
    def rows(self, payload):
        return list(csv.DictReader(io.StringIO(payload.decode()), delimiter="\t"))

    def test_identical_audit_records_keep_distinct_stable_ids_and_occurrences(self):
        records = [("OPEN", "dart-link-review", "tests/ReviewTest.kt", "assertion not verified", "compare behavior")]*2
        with patch.object(unit121.audit_unit119, "audit", return_value=records):
            first = unit121.build(Path("unused"))
            second = unit121.build(Path("unused"))
        rows = self.rows(first)
        self.assertEqual(first, second)
        self.assertEqual(["1", "2"], [row["occurrence"] for row in rows])
        self.assertEqual(2, len({row["row_id"] for row in rows}))
        self.assertEqual(rows[0]["group"], rows[1]["group"])
        self.assertEqual("135", rows[0]["owner"])
        self.assertEqual("未测", rows[0]["status"])

    def test_errors_and_explicit_limitations_have_distinct_dispositions(self):
        records = [
            ("ERROR", "stale-upstream-path", "media/audio.kt", "target is absent", "repair source"),
            ("OPEN", "capability-exclusion", "feature-capabilities.md:8", "REQUIRES_SERVER", "server required; verify boundary"),
        ]
        with patch.object(unit121.audit_unit119, "audit", return_value=records):
            rows = self.rows(unit121.build(Path("unused")))
        self.assertEqual(["差异", "受限"], [row["status"] for row in rows])
        self.assertEqual(["122", "128"], [row["owner"] for row in rows])

    def test_next_action_does_not_classify_or_change_identity(self):
        results = []
        for instruction in ("inspect host limitation and missing backup", "verify"):
            record = ("OPEN", "dart-link-review", "NoteEditorTest.kt", "route=foo", instruction)
            with patch.object(unit121.audit_unit119, "audit", return_value=[record]):
                results.append(self.rows(unit121.build(Path("unused")))[0])
        self.assertEqual(results[0]["row_id"], results[1]["row_id"])
        self.assertEqual("130", results[0]["owner"])
        self.assertEqual("未测", results[0]["status"])

    def test_source_lead_shares_group_but_not_identity(self):
        records = [
            ("OPEN", "dart-link-review", "a.kt", "", ""),
            ("OPEN", "locator-gap", "test-source:a.kt:1:A", "", ""),
        ]
        with patch.object(unit121.audit_unit119, "audit", return_value=records):
            a, b = self.rows(unit121.build(Path("unused")))
        self.assertEqual(a["group"], b["group"])
        self.assertNotEqual(a["row_id"], b["row_id"])

    def test_distinct_assertions_keep_method_context(self):
        table = b"source\tline\ttest\tsetup\taction\tassertions\na.kt\t1\tm\ts\ta\tx\na.kt\t1\tm\ts\ta\ty\n"
        records = [("OPEN", "test-intent-unreviewed", "a.kt:1:m", "", "")] * 2
        with patch.object(unit121.audit_unit119, "audit", return_value=records), \
                patch.object(unit121.unit96, "build", return_value=table):
            a, b = self.rows(unit121.build(Path("unused")))
        self.assertNotEqual(a["group"], b["group"])
        self.assertEqual(["x", "y"], [a["assertions"], b["assertions"]])
        self.assertEqual(("a.kt", "m", "s", "a"), tuple(a[k] for k in ("source", "method", "setup", "action")))

    def test_missing_input_is_preserved_as_a_traceable_audit_error(self):
        with tempfile.TemporaryDirectory() as tmp:
            rows = self.rows(unit121.build(Path(tmp) / "missing"))
        self.assertEqual(1, len(rows))
        self.assertEqual("index-build-failed", rows[0]["check"])
        self.assertEqual("差异", rows[0]["status"])
        self.assertTrue(rows[0]["row_id"])


if __name__ == "__main__":
    unittest.main()
