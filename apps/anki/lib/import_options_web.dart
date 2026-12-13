/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:file_picker_web/file_picker_web.dart';

// file_picker_web 4 preloads before our size checks. Remove this override
// when upgrading to a picker that reads on demand by default.
const importOptions = FilePickerWebOptions(
  // ignore: deprecated_member_use
  withData: false,
);
