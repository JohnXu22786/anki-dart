# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
import unittest
from pathlib import Path
import re

from ci_platform_risk import (
    PLATFORMS,
    parse_manual_platforms,
    select_for_event,
    select_platforms,
)


class PlatformRiskSelectionTest(unittest.TestCase):
    def test_platform_specific_paths_select_only_their_lane(self):
        self.assertEqual(select_platforms(["apps/anki/android/app/build.gradle"]), {"android"})

    def test_shared_bridge_paths_select_all_lanes(self):
        self.assertEqual(
            select_platforms(["apps/anki/rust/anki_core_bridge/src/lib.rs"]),
            set(PLATFORMS),
        )
        self.assertEqual(select_platforms(["apps/anki/tool/ci/android_emulator_acceptance.sh"]), set(PLATFORMS))
        self.assertEqual(select_platforms(["apps/anki/lib/core_backend_transport_native.dart"]), set(PLATFORMS))

    def test_unknown_paths_fail_safe_to_all_lanes(self):
        self.assertEqual(select_platforms(["apps/anki/new-target/config.yaml"]), set(PLATFORMS))

    def test_documentation_paths_skip_expensive_platform_lanes(self):
        self.assertEqual(select_platforms(["README.md", "docs/PLATFORM_MATRIX.md"]), set())

    def test_application_ui_and_unit_tests_skip_platform_lanes(self):
        self.assertEqual(
            select_platforms(["apps/anki/lib/deck_picker.dart", "apps/anki/test/deck_picker_test.dart"]),
            set(),
        )

    def test_web_sqlite_and_platform_bridge_paths_select_targeted_lanes(self):
        self.assertEqual(select_platforms(["packages/anki_collection_sqlite/lib/sqlite.dart"]), {"web"})
        self.assertEqual(select_platforms(["apps/anki/android/app/build.gradle.kts"]), {"android"})
        self.assertEqual(select_platforms(["apps/anki/lib/database_check_capacity_android.dart"]), {"android", "linux"})
        self.assertEqual(select_platforms(["apps/anki/ios/Runner/Info.plist"]), {"ios"})
        self.assertEqual(select_platforms(["apps/anki/lib/android_external_launch.dart"]), {"android"})
        self.assertEqual(select_platforms(["apps/anki/lib/reviewer_voice_file_store_web.dart"]), {"web"})
        self.assertEqual(select_platforms(["apps/anki/lib/reviewer_tts_linux_io.dart"]), {"linux"})
        self.assertEqual(
            select_platforms(["apps/anki/lib/reviewer_voice_file_store_io.dart"]),
            set(PLATFORMS) - {"web"},
        )
        self.assertEqual(select_platforms(["apps/anki/rust/anki_core_bridge/src/lib.rs"]), set(PLATFORMS))
        self.assertEqual(select_platforms(["apps/anki/lib/shared_decks_file_store_native.dart"]), set(PLATFORMS))

    def test_manual_and_scheduled_dispatch_choose_exact_platforms(self):
        self.assertEqual(parse_manual_platforms("web, ios"), {"web", "ios"})
        self.assertEqual(select_for_event("schedule"), set(PLATFORMS))
        self.assertEqual(select_for_event("workflow_dispatch", manual="android,macos"), {"android", "macos"})

    def test_push_event_does_not_select_platform_builds(self):
        self.assertEqual(select_for_event("push"), set())

    def test_workflow_trigger_contract_uses_pr_daily_and_manual_runs(self):
        workflow = Path(".github/workflows/ci.yml").read_text(encoding="utf-8")
        triggers = re.search(r"(?ms)^on:\n(.*?)(?=^permissions:)", workflow)
        self.assertIsNotNone(triggers)
        trigger_block = triggers.group(1)
        self.assertIn("  pull_request:\n", trigger_block)
        self.assertIn('    - cron: "0 21 * * *"', trigger_block)
        self.assertIn("  workflow_dispatch:\n", trigger_block)
        self.assertNotIn("  push:\n", trigger_block)
        dart_job = re.search(r"(?ms)^  dart:\n(.*?)(?=^  anki-backend-storage:)", workflow)
        flutter_job = re.search(r"(?ms)^  flutter-test:\n(.*?)(?=^  flutter-web:)", workflow)
        self.assertIsNotNone(dart_job)
        self.assertIsNotNone(flutter_job)
        self.assertRegex(
            dart_job.group(1),
            r"(?s)uses: actions/checkout@v4\n\s+with:\n\s+fetch-depth: 0",
        )
        self.assertRegex(
            flutter_job.group(1),
            r"(?s)name: Check out repository\n\s+uses: actions/checkout@v4\n\s+with:\n\s+fetch-depth: 0\n\s+- name: Select platform lanes",
        )
        self.assertEqual(flutter_job.group(1).count("uses: actions/checkout@v4"), 1)
        for platform in ("web", "android", "linux", "windows", "macos", "ios"):
            self.assertIn(f"if: ${{{{ !cancelled() && needs.flutter-test.outputs.{platform} == 'true' }}}}", workflow)


if __name__ == "__main__":
    unittest.main()
