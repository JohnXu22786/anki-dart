# Unit 13 import, export, sync, and account audit

The shared Deck Picker now has a platform file-selection route for APKG,
COLPKG, CSV, and text files. `file_picker` supplies a selected file handle;
the app validates its extension/name, passes the plugin's cross-platform
single-use byte stream through `ImportFile` to the optional
`AppServices.importFile` callback, and does not retain the URI/path or buffer
the full file. The callback must consume the stream once.
Picker cancellation is a no-op. File-read/backend failures are visible and can be
retried; a successful callback reloads the active deck list and displays its
summary. This route does not implement an importer: default `AppServices`
leaves that callback unset and reports the existing unavailable state.

## Source and backend contract

- AnkiDroid 2.25.3 `ImportViewModel.kt::triggerImportAdd/Replace` is mapped to
  `lib/src/import_action_routing.dart`; those functions only forward an action
  and original path to a host subscriber. `Import.kt` owns the Android content
  URI/file adapter, and its import execution remains host-side.
- `packages/anki_backend_protocol/proto/anki/import_export.proto` defines
  Core `ImportExportService` and `BackendImportExportService` requests. The
  checked-in package contains generated protobuf messages and generic client
  stubs, not a Core backend implementation or concrete RPC transport that can
  invoke them.
- `packages/anki_collection_sqlite` implements detached APKG export and text
  export. It has no APKG/COLPKG/CSV importer, collection-package export, or
  reset API. `apps/anki/lib/app_services.dart` already connects APKG and
  note/card text export to those existing operations; collection-package
  export is still rejected as unsupported.
- `packages/anki_backend_protocol/proto/anki/sync.proto` defines login,
  status, sync, full upload/download, abort, and media RPC contracts. The app
  has no backend RPC transport/client, sync host service, secure credential
  store, or async progress/abort bridge. `CollectionSqliteStorage` cannot
  execute these RPCs.
- Profile switching exists, but neither `ProfileRepository` nor
  `CollectionRuntime` offers collection reset/deletion semantics. Reusing
  profile deletion or file deletion would not be a safe substitute for Core's
  reset and migration contract.

## Required host integration to finish Unit 13

The host must provide a Core backend/runtime handle bound to the initialized
active collection, implement the generated package import/export and sync
service contracts, bridge progress and abort events, and store sync auth in a
platform secure store. It should expose a reset operation that closes/flushed
the current collection and returns the resulting open/reset state. The shared
app can then bind the injected import callback and add typed sync/reset flows
without moving Core algorithms or generated protocol logic into Flutter.
