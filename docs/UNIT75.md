# Preference inventory

Run `python3 -B tool/unit75.py /path/to/AnkiDroid > docs/UNIT75_PREFERENCES.tsv` against 2.25.3.
Rows preserve all 289 XML occurrences, including 39 unkeyed elements and repeat references to 237 distinct key resources. Module assignments come from Unit 72. A category or navigation key does not imply a stored value.

The widget and XML defaults are source declarations. The type uses direct Prefs.kt delegates or standard widget types where available. The Prefs default column only extracts literal boolean, integer and string defaults. A dash denotes an absent XML attribute. Unknown indicates unverified behavior, including dynamic defaults and custom storage. The final columns describe verified Dart read sites, not a promise of live updates.

GlobalPreferencesScreen searches localized sections. The shared settings and reviewer screens read device values from SharedPreferencesAsync. ReviewerDisplayPreferences projects old zoom and wake values without writing or touching any collection. Explicit current keys win. Other settings require their owning module's verification before adding a migration.

AnkiDroid and this application have separate private stores. Use Settings → Reading and display → Import (XML) with an exported Android SharedPreferences map of at most 1 MiB. Only cardZoom, imageZoom, answerButtonSize (or answerBtnSize) and keepScreenOn are considered. Existing projected values win, button sizes are bounded to 80–160%, and repeated imports fill only missing settings. No Android filesystem permissions are requested.
