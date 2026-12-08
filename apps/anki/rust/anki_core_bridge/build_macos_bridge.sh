#!/bin/sh
# Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
set -eu

bridge_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
if [ -z "${TARGET_BUILD_DIR:-}" ] || [ -z "${CONTENTS_FOLDER_PATH:-}" ]; then
  echo "Xcode must provide TARGET_BUILD_DIR and CONTENTS_FOLDER_PATH" >&2
  exit 1
fi

cargo build --locked --release --manifest-path "$bridge_dir/Cargo.toml"
frameworks_dir="$TARGET_BUILD_DIR/$CONTENTS_FOLDER_PATH/Frameworks"
target_dir="${CARGO_TARGET_DIR:-$bridge_dir/target}"
mkdir -p "$frameworks_dir"
install -m 755 \
  "$target_dir/release/libanki_core_bridge.dylib" \
  "$frameworks_dir/libanki_core_bridge.dylib"
