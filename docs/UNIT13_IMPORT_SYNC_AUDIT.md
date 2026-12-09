# Unit 13 import, export, sync, and account audit

Unit 13 is implemented for native Core targets through the active profile's
Anki Core collection. Web keeps its SQLite/WASM collection and does not expose
the Core-only import, sync, or account operations.

## Connected native flows

- APKG and COLPKG imports stage the single-use picker stream to a temporary
  file, call the pinned Core import service, and remove the staged file on
  completion or failure. CSV import reads Core metadata, applies the user's
  field/tag mapping, and invokes Core's CSV importer. Import errors remain
  visible in the Deck Picker and the deck list reloads after success.
- APKG and note/card text exports call Core's export services and deliver the
  generated file bytes through the host export boundary.
- Account login, status, collection sync, media sync, full upload/download,
  progress status, and abort use the generated Core sync RPCs. The app stores
  only the Core session token and endpoint in platform secure storage; it does
  not retain the password.
- These paths use `CoreCollectionFlows`,
  `CoreImportExportFileAdapter`, `SyncAuthStore`, and
  `CollectionDeckPickerRepository`. The native runtime holds Core as the sole
  writer while each flow runs.

## Remaining boundary

The pinned AnkiDroid 2.25.3 app source contains reset-card-progress actions but
no user-facing whole-collection reset flow. The pinned Core API also exposes no
safe whole-collection close/reset/reopen lifecycle, so the app does not offer
that unsupported operation by deleting a profile or collection file. This is
not a missing source product feature; card-progress reset remains a separate
feature. Web has no Core/WASM transport; its SQLite adapter does not implement
package/CSV import, Core export, or sync. These are explicit target gaps, not
unconnected native callbacks.

## Evidence

The RPC contracts are pinned under
`packages/anki_backend_protocol/proto/anki/import_export.proto` and
`sync.proto`. Runtime target selection is in
`apps/anki/lib/collection_runtime_platform_native.dart` and
`collection_runtime_platform_web.dart`. Core flow tests cover staged file
lifecycle, import mapping, export delivery, secure auth persistence, sync
status/progress/abort, and unsupported Web calls. The parity matrix records
the cross-platform status and the Unit 17 final integration gate.
