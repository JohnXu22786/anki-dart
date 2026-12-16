// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

Future<void> withProfileWrite(Future<void> Function() operation) => operation();

/// SharedPreferences can cache a stale file across processes. Keep the
/// versioned JSON intact, importing the old value only on first use.
/// A failed import leaves the old key untouched and no committed row.
Future<String?> nativeProfileRecord(
  Future<String?> Function() legacy,
  String? Function(String?)? change, {
  String? databasePath,
}) async {
  final location =
      databasePath ??
      path.join(
        (await getApplicationSupportDirectory()).path,
        'profiles.sqlite3',
      );
  final db = sqlite3.open(location);
  try {
    db.execute('PRAGMA busy_timeout=3000');
    db.execute(
      'CREATE TABLE IF NOT EXISTS profiles (id INTEGER PRIMARY KEY, data TEXT)',
    );
    String? read() =>
        db.select('SELECT data FROM profiles WHERE id=1').firstOrNull?['data']
            as String?;
    final current = read();
    if (current != null && change == null) return current;
    // Do not hold a database lock across any asynchronous operation.
    final seed = current == null ? await legacy() : null;
    db.execute('BEGIN IMMEDIATE');
    final stored = read();
    final before = stored ?? seed;
    final after = change == null ? before : change(before);
    if (after != null && after != stored) {
      db.execute('INSERT OR REPLACE INTO profiles(id,data) VALUES (1,?)', [
        after,
      ]);
    }
    db.execute('COMMIT');
    return after;
  } finally {
    db.close();
  }
}
