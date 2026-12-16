# Device XML migration

The 289 occurrences in [the frozen inventory](UNIT75_PREFERENCES.tsv)
use the following rules. Filter by dartStorage and key to reproduce the audit.

| Storage | Rows | XML decision |
|---|---:|---|
| device | 70 | Only the seven keys below have checked display mappings. Leave the other 63 alone. |
| device (manual board mapping) | 4 | Remap inputs manually. |
| collection | 5 | Keep the active collection authoritative. |
| native collection | 4 | Browser retention has different units. |
| no direct value | 57 | No scalar to migrate. |
| no key | 39 | No stable identifier. |
| unknown | 110 | Leave unresolved until a matching consumer and storage scope are verified. |

Only the explicit picker reads XML. Preview lists new supported controls.
At most 20 unknown identifier names are shown with the total unknown count. Existing local settings win, including false. Invalid, unknown and out-of-range
entries are skipped without displaying private values. An empty
map fails. Nonempty unsupported maps show counts without an import button. The strict parseDisplayPreferences helper rejects both cases. The last valid occurrence wins within a key. A cancelled preview
writes nothing. Reopen the browser to refresh display settings.

* cardZoom and imageZoom accept integer percentages 50–200.
* answerButtonSize takes precedence over answerBtnSize, both 80–160.
* relativeCardBrowserFontSize accepts 10–200.
* keepScreenOn and card_browser_show_media_filenames take booleans.

All six values use device fallback keys. There is no account, endpoint,
collection or permission migration. Individual writes are resumable on retry.
