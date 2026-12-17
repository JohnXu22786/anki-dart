// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';
import 'package:web/web.dart' as web;
import 'package:anki_app/profile_write_web.dart';

Future<void> main() async {
  final store = web.window.localStorage;
  await withProfileWrite(() async {
    final before = int.parse(store.getItem('counter') ?? '0');
    await Future<void>.delayed(const Duration(milliseconds: 250));
    store.setItem('counter', '${before + 1}');
  });
  web.document.title = 'done';
}
