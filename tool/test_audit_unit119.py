import unittest
from pathlib import Path
import csv
import hashlib
import io
import tempfile
from unittest.mock import patch

import audit_unit119


class Unit119AuditTest(unittest.TestCase):
    def test_surface_only_and_builder_open_remain_unresolved(self):
        for status in ("surface-only", "builder-open", "inventory-only", "limited", "manifest-match"):
            self.assertNotIn(status, audit_unit119.RESOLVED_LOCATOR_STATUSES)

    def test_audit_records_missing_links_and_unreviewed_test_with_actions(self):
        with tempfile.TemporaryDirectory() as tmp:
            upstream = Path(tmp) / "upstream"
            (upstream / "src").mkdir(parents=True)
            (Path(tmp) / "apps/anki/docs").mkdir(parents=True)
            (Path(tmp) / "apps/anki/docs/feature-capabilities.md").write_text(
                "| X | REQUIRES_SERVER | blocker |\n`PARTIAL` and `REQUIRES_SERVER` describe table states.\n",
                encoding="utf-8",
            )
            source = upstream / "src/Test.kt"
            source.write_text("@Test fun behavior() {}", encoding="utf-8")
            digest = hashlib.sha256(source.read_bytes()).hexdigest()
            locators = [{
                "kind": "test-source", "source": "src/Test.kt", "occurrence": "0",
                "identifier": "Test", "review_status": "limited",
                "limitation": "not direct coverage", "module_test_lead": "missing_test.dart",
                "module_lead": "missing_route.dart",
            }]
            tests = [{"source": "src/Test.kt", "sha256": digest, "line": "4",
                      "test": "behavior", "limitations": "lexical leads only"},
                     {"source": "src/Test.kt", "sha256": digest, "line": "8",
                      "test": "reviewedBehavior", "limitations": "reviewed upstream intent only"}]
            loccsv = io.StringIO(); lw = csv.DictWriter(loccsv, fieldnames=locators[0], delimiter="\t")
            lw.writeheader(); lw.writerows(locators)
            testcsv = io.StringIO(); tw = csv.DictWriter(testcsv, fieldnames=tests[0], delimiter="\t")
            tw.writeheader(); tw.writerows(tests)
            with patch.object(audit_unit119.unit95, "build", return_value=loccsv.getvalue().encode()), \
                 patch.object(audit_unit119.unit96, "build", return_value=testcsv.getvalue().encode()), \
                 patch.object(audit_unit119.unit93, "ROOT", Path(tmp)):
                rows = audit_unit119.audit(upstream)
            checks = {r[1] for r in rows}
            self.assertIn("dart-link-review", checks)
            self.assertIn("test-intent-unreviewed", checks)
            self.assertIn("test-parity-unverified", checks)
            self.assertIn("locator-gap", checks)
            self.assertIn("capability-exclusion", checks)
            self.assertEqual(sum(r[1] == "capability-exclusion" for r in rows), 1)
            self.assertTrue(all(r[0] == "OPEN" and r[4] for r in rows))

    def test_audit_returns_error_row_when_index_generation_fails(self):
        with patch.object(audit_unit119.unit95, "build", side_effect=ValueError("missing pinned anchor")):
            rows = audit_unit119.audit(Path("/does/not/matter"))
        self.assertEqual(rows[0][0:2], ("ERROR", "index-build-failed"))
        self.assertTrue(rows[0][4])

    def test_audit_reports_unmatched_preference_join(self):
        with patch.object(audit_unit119.unit95, "build", side_effect=KeyError("preference occurrence")):
            rows = audit_unit119.audit(Path("/pinned"))
        self.assertEqual(rows[0][0:2], ("ERROR", "index-build-failed"))
        self.assertIn("preference join", rows[0][4])

    def test_audit_fails_when_capability_matrix_is_missing(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            with patch.object(audit_unit119.unit95, "build", return_value=b"kind\tsource\toccurrence\tidentifier\treview_status\tlimitation\tmodule_test_lead\tmodule_lead\n"), \
                 patch.object(audit_unit119.unit96, "build", return_value=b"source\tsha256\tline\ttest\tlimitations\n"), \
                 patch.object(audit_unit119.unit93, "ROOT", root):
                rows = audit_unit119.audit(root)
        self.assertIn(("ERROR", "capability-matrix-missing", str(root / "apps/anki/docs/feature-capabilities.md"), "V10 host/backend exclusions could not be checked", "restore the feature capability matrix and rerun the audit"), rows)


if __name__ == "__main__":
    unittest.main()
