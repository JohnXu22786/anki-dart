// SPDX-License-Identifier: GPL-3.0-or-later
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

const _profileBusyTimeoutMs = 3000;
const _profileSchemaSql =
    'CREATE TABLE IF NOT EXISTS profiles (id INTEGER PRIMARY KEY, data TEXT)';

bool _isProfileCreateBusy(SqliteException error) =>
    error.resultCode == 5 &&
    error.extendedResultCode == 5 &&
    error.causingStatement == _profileSchemaSql;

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
    db.execute('PRAGMA busy_timeout=$_profileBusyTimeoutMs');
    const createBudget = Duration(milliseconds: _profileBusyTimeoutMs);
    final createClock = Stopwatch()..start();
    try {
      db.execute(_profileSchemaSql);
    } on SqliteException catch (error) {
      if (!_isProfileCreateBusy(error) || createClock.elapsed >= createBudget) {
        rethrow;
      }
      // A contending connection may return plain BUSY before its configured
      // SQLite timeout. No transaction has begun; retry only this DDL, on this
      // connection, within the first attempt's deadline.
      db.execute('PRAGMA busy_timeout=0');
      try {
        const retryPause = Duration(milliseconds: 25);
        while (true) {
          final remaining = createBudget - createClock.elapsed;
          if (remaining <= Duration.zero) rethrow;
          await Future<void>.delayed(
            remaining < retryPause ? remaining : retryPause,
          );
          if (createClock.elapsed >= createBudget) rethrow;
          try {
            db.execute(_profileSchemaSql);
            break;
          } on SqliteException catch (retryError) {
            if (!_isProfileCreateBusy(retryError) ||
                createClock.elapsed >= createBudget) {
              rethrow;
            }
          }
        }
      } finally {
        db.execute('PRAGMA busy_timeout=$_profileBusyTimeoutMs');
      }
    }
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
