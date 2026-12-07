/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:flutter/widgets.dart';

Widget createPreviewerScriptWebView({
  required String document,
  required String documentToken,
  required ValueChanged<String> onCommand,
}) => throw UnsupportedError('The web card renderer is only available on Web.');
