/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';

import 'package:anki_app/shared_decks_file_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'validates ZIP package headers and deletes temporary download files',
    () async {
      final temp = await createSharedDecksTempFile(
        'shared.apkg',
        temporaryRoot: Directory.current.path,
      );
      final file = File(temp.path);
      await file.writeAsBytes([0x50, 0x4b, 0x03, 0x04, 0x01, 0x02]);

      expect(await temp.length(), 6);
      expect(await temp.hasZipPackageSignature(), isTrue);
      await file.writeAsBytes([0x00, 0x00, 0x00, 0x00]);
      expect(await temp.hasZipPackageSignature(), isFalse);

      await temp.delete();
      expect(await File(temp.path).exists(), isFalse);
    },
  );
}
