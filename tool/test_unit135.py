import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch
import hashlib

import unit135


class Unit135ParameterizedTestTest(unittest.TestCase):
    def test_extracts_parameterized_annotations_and_method_names(self):
        source = """// @ParameterizedTest fun fake() {}\nclass C {\n  @ParameterizedTest(name = \"{0}\")\n  fun `real case`(input: String) {}\n  @Test fun ordinary() {}\n}\n"""
        rows = unit135.extract("C.kt", source)
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0][1:4], ("3", "@ParameterizedTest", "real case"))

    def test_unsupported_signature_does_not_borrow_next_test(self):
        rows = unit135.extract("C.kt", "@ParameterizedTest fun <T> generic() {} @Test fun other() {}")
        self.assertEqual(rows[0][3], "")

    def test_inventory_digest_and_qualified_annotations(self):
        with TemporaryDirectory() as folder:
            path = Path(folder) / "C.kt"
            data = b'@org.junit.jupiter.params.ParameterizedTest @EnumSource(Flag::class) fun check(x: Int) {}'
            path.write_bytes(data)
            digest = hashlib.sha256(data).hexdigest()
            index = f"kind\tsource\tlabel\ntest-source\tC.kt\t{digest}\n".encode()
            with patch.object(unit135.unit95, "build", return_value=index):
                result = unit135.build(Path(folder)).decode()
                self.assertIn(f"\tcheck\t{digest}", result)
                path.write_bytes(b"")
                with self.assertRaises(ValueError):
                    unit135.build(Path(folder))

    def test_preserves_file_only_lead_without_annotations(self):
        ledger = (b"row_id\tsource\tmethod\tsetup\taction\tassertions\tnext_action\n"
                  b"1\tHelper.kt\t<file-level: no test method parsed>\t-\t-\t-\t-\n")
        inventory = (b"source\tkind\tmodule_lead\tmodule_test_lead\n"
                     b"Helper.kt\ttest-source\tapp.dart\tapp_test.dart\n")
        data, count = unit135.reconcile(ledger, inventory, b"source\tline\tmethod\n", "abc")
        self.assertEqual(count, 1)
        row, = unit135.records(data)
        self.assertEqual(row["row_id"], "1")
        self.assertIn("Helper.kt", row["blocker"])
        self.assertEqual(row["status"], "unverified")
        self.assertEqual(row["test_lead"], "app_test.dart")

    def test_mixed_file_has_independent_case_ids_and_counts(self):
        ledger = (b"row_id\tsource\tmethod\tsetup\taction\tassertions\tnext_action\n"
                  b"1\tC.kt\tordinary\ta\tb\tc\td\n")
        inventory = (b"source\tkind\tmodule_lead\tmodule_test_lead\n"
                     b"C.kt\ttest-source\tdoc.md\t-\n")
        extra = b"source\tline\tmethod\nC.kt\t5\tparameterized\n"
        review = dict(setup="a", action="b", assertions="c", row_id="1", status="verified-unit", implementation="lib.dart",
                      test="test.dart", evidence_revision="abc", reproduce="run", next_action="none")
        with patch.object(unit135, "same_sources", return_value=False):
            stale, count = unit135.reconcile(ledger, inventory, extra, "abc", [review])
            self.assertEqual(count, 2)
            self.assertEqual(next(unit135.records(stale))["status"], "unverified")
        with patch.object(unit135, "same_sources", return_value=True):
            data, count = unit135.reconcile(ledger, inventory, extra, "abc", [review])
        first, second = unit135.records(data)
        self.assertEqual(count, 1)
        self.assertEqual(first["status"], "verified-unit")
        self.assertEqual(second["row_id"], "parameterized:C.kt:5")
        self.assertEqual(second["setup"], "")
        self.assertEqual(second["status"], "unverified")
        self.assertIn("Inspect parameter provider", second["reproduce"])
        self.assertIn("C.kt:5", second["blocker"])
        review["sha256"] = "different"
        with self.assertRaisesRegex(ValueError, "stale review"):
            unit135.reconcile(ledger, inventory, extra, "abc", [review])
        review["setup"] = ""
        with self.assertRaises(ValueError):
            unit135.reconcile(ledger, inventory, extra, "abc", [review])

    def test_moving_head_is_not_stored_evidence(self):
        item = dict(evidence_revision="HEAD", implementation="tool/unit135.py",
                    test="tool/test_unit135.py")
        with patch.object(unit135.subprocess, "run") as run:
            self.assertFalse(unit135.same_sources(item, "1234567"))
            run.assert_not_called()
