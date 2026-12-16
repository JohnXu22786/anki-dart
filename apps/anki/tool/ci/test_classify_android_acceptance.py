import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from classify_android_acceptance import classify


class AndroidAcceptanceClassifierTest(unittest.TestCase):
    def test_disconnect_before_acceptance_is_load_failure(self):
        self.assertEqual(
            classify("Lost connection to device", 1), "emulator_load_failure"
        )

    def test_vm_service_disappeared_while_loading_test_is_load_failure(self):
        self.assertEqual(
            classify(
                'Failed to load ".../platform_acceptance_journey_test.dart": Instance of ''VmServiceDisappearedException''',
                1,
            ),
            "emulator_load_failure",
        )

    def test_framework_assertion_before_acceptance_marker_stays_unknown(self):
        self.assertEqual(
            classify("TestFailure: Expected: true\nActual: false", 1),
            "unknown_failure",
        )

    def test_assertion_after_acceptance_started_is_not_load_failure(self):
        self.assertEqual(
            classify(
                "acceptance: opening isolated Core collection\nExpected: true\nActual: false",
                1,
            ),
            "acceptance_assertion_failure",
        )

    def test_runtime_after_marker_is_not_mislabeled_as_load_failure(self):
        self.assertEqual(
            classify("acceptance: opening isolated Core collection\nException", 1),
            "acceptance_runtime_failure",
        )

    def test_unrecognized_failure_stays_unknown(self):
        self.assertEqual(classify("Gradle failed", 1), "unknown_failure")

    def test_success_is_based_on_original_exit_code(self):
        self.assertEqual(classify("", 0), "passed")


if __name__ == "__main__":
    unittest.main()
