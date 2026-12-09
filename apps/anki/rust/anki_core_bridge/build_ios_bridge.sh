#!/bin/sh
# Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
set -eu

bridge_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
case "${PLATFORM_NAME:-}" in
  iphoneos)
    target="aarch64-apple-ios"
    ;;
  iphonesimulator)
    simulator_arch="${CURRENT_ARCH:-}"
    case "$simulator_arch" in
      arm64|x86_64) ;;
      *)
        simulator_arch=""
        for candidate in ${ARCHS:-} "$(uname -m)"; do
          case "$candidate" in
            arm64|x86_64)
              simulator_arch="$candidate"
              break
              ;;
          esac
        done
        ;;
    esac
    case "$simulator_arch" in
      arm64) target="aarch64-apple-ios-sim" ;;
      x86_64) target="x86_64-apple-ios" ;;
      *)
        echo "Unsupported iOS Simulator architecture: CURRENT_ARCH=${CURRENT_ARCH:-unset}, ARCHS=${ARCHS:-unset}, host=$(uname -m)" >&2
        exit 1
        ;;
    esac
    ;;
  *) echo "Unsupported iOS platform: ${PLATFORM_NAME:-unset}" >&2; exit 1 ;;
esac

CARGO_TARGET_DIR="$bridge_dir/target" cargo build --locked --release --target "$target" \
  --manifest-path "$bridge_dir/Cargo.toml"
