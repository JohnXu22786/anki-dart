# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
"""Select expensive platform CI lanes from changed paths."""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
from pathlib import PurePosixPath

PLATFORMS = ("web", "android", "linux", "windows", "macos", "ios")
NATIVE_PLATFORMS = set(PLATFORMS) - {"web"}
PLATFORM_PATHS = {
    "web": ("apps/anki/web/", "apps/anki/tool/web_", "packages/anki_collection_sqlite/"),
    "android": ("apps/anki/android/", "apps/anki/integration_test/android_", "apps/anki/lib/android_"),
    "linux": ("apps/anki/linux/", "apps/anki/integration_test/linux_"),
    "windows": ("apps/anki/windows/", "apps/anki/integration_test/windows_"),
    "macos": ("apps/anki/macos/", "apps/anki/integration_test/macos_"),
    "ios": ("apps/anki/ios/", "apps/anki/integration_test/ios_"),
}
PLATFORM_SUFFIXES = {
    "web": ("_web.dart",),
    "android": ("_android.dart",),
    "linux": ("_linux.dart", "_linux_io.dart"),
    "windows": ("_windows.dart",),
    "macos": ("_macos.dart",),
    "ios": ("_ios.dart",),
}
SHARED_RISK_PREFIXES = (
    "apps/anki/rust/anki_core_bridge/",
    "apps/anki/pubspec.",
    "apps/anki/analysis_options.yaml",
    "apps/anki/tool/ci/",
    "apps/anki/integration_test/",
    "apps/anki/lib/core_backend_transport_native.dart",
    "apps/anki/lib/collection_runtime_platform_native.dart",
    "apps/anki/lib/core_import_export_file_adapter_native.dart",
    "apps/anki/lib/profile_write_native.dart",
    "apps/anki/lib/shared_decks_file_store_native.dart",
    "apps/anki/test/core_backend_integration_test.dart",
)
ANDROID_LINUX_RISK_PREFIXES = ("apps/anki/lib/database_check_capacity_android.dart",)
KNOWN_NON_PLATFORM_PREFIXES = (
    "ANKIDROID_UPSTREAM.md",
    "ANKIIDROID_UPSTREAM.md",
    "COPYING",
    "LICENSES/",
    "NOTICE.md",
    "README.md",
    ".github/",
    "docs/",
    "apps/anki/lib/",
    "apps/anki/test/",
    "lib/",
    "test/",
    "tool/",
    "packages/anki_backend_protocol/",
    "packages/anki_scheduler_timing/",
    "packages/anki_backend_models/",
    "packages/anki_backend_storage/",
    "packages/anki_collection_schema/",
    "packages/anki_search_parser/",
    "packages/anki_search_sql/",
    "pubspec.lock",
    "pubspec.yaml",
)


def select_platforms(paths: list[str]) -> set[str]:
    """Return platform lanes needed for paths, failing safe on unknown paths."""
    selected: set[str] = set()
    for raw_path in paths:
        path = str(PurePosixPath(raw_path))
        if path.startswith(SHARED_RISK_PREFIXES):
            return set(PLATFORMS)
        if path.startswith(ANDROID_LINUX_RISK_PREFIXES):
            selected.update(("android", "linux"))
            continue
        if path.startswith("apps/anki/lib/"):
            filename = path.rsplit("/", maxsplit=1)[-1]
            if filename.endswith("_native.dart"):
                return set(PLATFORMS)
            if filename.endswith("_linux_io.dart"):
                selected.add("linux")
                continue
            if filename.endswith("_io.dart"):
                selected.update(NATIVE_PLATFORMS)
                continue
            matched = False
            for platform, suffixes in PLATFORM_SUFFIXES.items():
                if filename.endswith(suffixes):
                    selected.add(platform)
                    matched = True
            if filename.startswith("android_"):
                selected.add("android")
                matched = True
            if matched:
                continue
        matched = False
        for platform, prefixes in PLATFORM_PATHS.items():
            if path.startswith(prefixes):
                selected.add(platform)
                matched = True
        if matched:
            continue
        if path.startswith(KNOWN_NON_PLATFORM_PREFIXES):
            continue
        # New top-level or app paths may affect packaging or bridge behavior.
        return set(PLATFORMS)
    return selected


def parse_manual_platforms(value: str) -> set[str]:
    requested = {item.strip() for item in value.split(",") if item.strip()}
    if requested == {"all"}:
        return set(PLATFORMS)
    if "all" in requested or not requested or not requested <= set(PLATFORMS):
        raise ValueError(f"Invalid platform selection: {value}")
    return requested


def select_for_event(event: str, paths: list[str] = (), manual: str = "all") -> set[str]:
    if event == "schedule":
        return set(PLATFORMS)
    if event == "workflow_dispatch":
        return parse_manual_platforms(manual)
    if event == "pull_request":
        return select_platforms(paths)
    return set()


def changed_paths(base: str, head: str) -> list[str]:
    result = subprocess.run(
        [
            "git",
            "diff",
            "--no-renames",
            "--name-only",
            "--diff-filter=ACDMRT",
            "-z",
            f"{base}...{head}",
        ],
        check=True,
        capture_output=True,
        text=True,
    )
    return [path for path in result.stdout.split("\0") if path]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--base")
    parser.add_argument("--head")
    parser.add_argument("--manual-platforms")
    parser.add_argument("--all-platforms", action="store_true")
    args = parser.parse_args()
    if args.all_platforms:
        selected = select_for_event("schedule")
    elif args.manual_platforms is not None:
        try:
            selected = select_for_event("workflow_dispatch", manual=args.manual_platforms)
        except ValueError as error:
            print(error, file=sys.stderr)
            return 2
    else:
        if not args.base or not args.head:
            parser.error("--base and --head are required unless manual/all mode is used")
        try:
            selected = select_platforms(changed_paths(args.base, args.head))
        except (subprocess.CalledProcessError, OSError) as error:
            print(f"Could not determine changed paths; enabling all platform lanes: {error}", file=sys.stderr)
            selected = set(PLATFORMS)
    output = os.environ.get("GITHUB_OUTPUT")
    if not output:
        print("GITHUB_OUTPUT is required", file=sys.stderr)
        return 2
    with open(output, "a", encoding="utf-8") as stream:
        for platform in PLATFORMS:
            stream.write(f"{platform}={'true' if platform in selected else 'false'}\n")
    print(f"Selected platform lanes: {', '.join(sorted(selected)) or 'none'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
