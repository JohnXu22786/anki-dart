# Flutter feature capability matrix

This matrix describes the Flutter app's collection/runtime boundaries. A
capability is determined by its connected backend and host adapter; it is not
inferred from the fact that a screen or protocol type exists.

See [V10 six-target validation](../../../docs/UNIT120.md) for candidate-specific
build, launch, and browser journey evidence and the limits of that evidence.

| Feature | Status | Current behavior and dependency |
| --- | --- | --- |
| Deck review, note editing, scheduling, and collection changes | IMPLEMENTED | Core is the complete supported collection backend. SQLite supports the implemented local paths and keeps its existing behavior. |
| SQLite question, answer, and styling edits | IMPLEMENTED | The SQLite adapter persists these editable values. |
| Card template editing and preview | PARTIAL | Both backends support structural edits, stock restore, per-template browser formats and preview. Target deck editing excludes cloze. Viewport-dependent CSS may suppress visible media during pre-layout checks. The shared Dart renderer handles nested conditions and supported built-in filter chains. Unsupported custom filters raise errors. Custom template output can differ from Core. |
| AnkiWeb account and sync | NOT_IMPLEMENTED | Third-party access is excluded by the service terms. Only explicitly configured self-hosted servers are eligible. |
| [Self-hosted transfers](self-hosted-sync.md) | REQUIRES_SERVER | Native Core can sync with a configured private server. The opt-in Web bridge transfers whole portable snapshots between Web profiles. It cannot perform incremental Core sync. |
| `.apkg` and `.colpkg` import | PARTIAL | Core hosts use Core import/export services and a host file adapter. Web merges legacy and modern schema 18 APKG into compatible existing note types and normal decks. The local importer previews study progress and requests explicit consent for up to 500,000 reviews. It retains matching notes, remaps cards by note and template, skips identical reviews and rejects conflicting progress. Empty filtered decks before exporting. COLPKG remains a separate full-collection restore. Modern packages allow 2,044 media files. Limits: 64 MiB input, 2,048 entries, 128 MiB expanded archive, 64 KiB metadata, 64 MiB collection DB, 2 MiB media manifest, 16 MiB per media file, 100 note types, 200 fields/templates, 100,000 notes, 200,000 cards and 500,000 tags (10,000 per note). Note fields are at most 1 MiB per note; tags are at most 64 KiB per note; GUIDs are at most 256 bytes. Note-type/template protobufs and type/field names have 1 MiB/256-byte limits. Queried schema columns must be ordinary columns without defaults. Other hosts need Core and a file adapter. |
| CSV/TSV/TXT import | IMPLEMENTED | Delimited TXT uses the CSV mapping preview. Core imports on native hosts. Local TXT defaults to tabs unless a separator is declared or changed in preview. Local UTF-8 imports support field mapping, duplicate handling and one-based `#deck column:X` and `#notetype column:Y` directives for existing destinations. Invalid mappings abort the batch. |
| Shared deck download/search | PARTIAL | [AnkiWeb terms](https://ankiweb.net/account/terms) permit browsing and exclude third-party clients. Open the catalog in the system browser and select a saved APKG. SQLite asks for confirmation before merging study progress. |
| SQLite database check, filtered-deck maintenance, and local export | IMPLEMENTED | Local checks and exports use SQLite. Both backends can edit existing filtered decks. Stale changes require reloading. |
| Statistics | PARTIAL | Local reports filter by search, deck and date range. Counts describe current cards. Daily review counts and time use the scheduler rollover. True retention distinguishes young and mature reviews over six periods within the report range. Added cards, future due, intervals, stability, ease, difficulty, hours, buttons and retrievability graphs require Core. |
| Media Check | PARTIAL | Static scans resolve literal references and supported field substitutions in HTML, sound and video markers. They report uncertain dynamic references. Unresolved references block local moves and cleanup. Review selections before moving files. Browser trash survives reload, skips conflicting names during restore and supports permanent purge after a counted, confirmed preview. Keep a separate backup before cleanup. Core also supports tagging missing notes. |
| Backup history and portable backup | PARTIAL | Core handles native backups. Browser snapshots belong to one origin and profile and normally exclude media. Portable unencrypted `.ankibackup` files include media and are limited to 128 MiB. Snapshot downloads from the bridge first save a local safety copy with media. Web Backup history also exports and restores schema 18 COLPKG as full replacement. Storage quotas apply. |
| Browser selection and batch actions | PARTIAL | Select all results and edit a single selected note. Both backends support due dates and immediate grading. SQLite supports batch tag changes, compatible note-type conversions with a mapping preview, moves and resets including filtered and FSRS cards. Repositioning active new cards preserves memory and updates the home position of filtered cards. Manual grading and due-date changes retain separate state restrictions. |
| Empty cards | PARTIAL | Core and SQLite preview affected cards and notes. Recheck the report before deletion, optionally keep the last card and undo the deletion. Uncertain renders are protected. |
| Typed answers | PARTIAL | The shared input honors nosuggest. SQLite uses Dart for field and cloze comparison, including accent handling and HTML escaping. Long answers use bounded difference highlighting. |
| Reviewer controls and drawing | PARTIAL | Button slots, keyboard bindings and whiteboard controls use shared Flutter settings. Drawing is session-only. Template JavaScript user actions have no equivalent binding. |
| Legacy preference import | PARTIAL | An explicitly selected AnkiDroid XML export supplies six display preferences through seven recognized keys. See [V9 validation](../../../docs/UNIT94.md) for the test scope. |
| Saved Browser searches and note editing | PARTIAL | Run saved searches, insert images and convert existing notes with field and template mappings. Review proposed mappings before confirming data loss. Local conversions use SQLite transactions and undo. |
| Image Occlusion editing | PARTIAL | The shared Flutter editor supports rectangles, ellipses, polygons, text, grouping, keyboard controls and undo on Core and SQLite. Rotate, mirror and trim update the image and masks together. Text annotations follow the same transforms and can be restored with undo. Unsupported markup is protected from overwrite. |
| Platform file selection, secure sync auth, reminders, and notifications | PARTIAL | Android and Apple hosts support scheduled notifications subject to permission. Conditional Apple reminders and Linux, Windows and Web use foreground or resume checks. A closed browser cannot deliver local reminders. Native credentials require secure storage. |
| Other Core-only deck actions | NOT_IMPLEMENTED | `CollectionDeckPickerRepository.performAction` rejects unimplemented action kinds. Add an explicit Core service route before exposing one. |

`PARTIAL` means the feature works only through a subset of available host and
backend combinations. `REQUIRES_SERVER` and `REQUIRES_NATIVE` identify missing
dependencies rather than a frontend-only limitation. When the dependency is
connected, capability checks should enable the existing route; until then the
UI must explain the requirement and must not report a successful operation.

### Editor clipboard

Normal paste uses plain text. Choose Paste HTML from the field formatting
menu to request HTML via pasteboard on Android, Windows and supported browsers.
On iOS, macOS and Linux copy HTML source as text. If only unformatted text is available, the action asks for HTML source and leaves the field unchanged. The action keeps basic formatting
and local image references, removes active elements and styles and rejects
remote images. It cannot import binary clipboard files. Use the media picker
to attach files. Browser support depends on permissions and clipboard formats.
Supports basic emphasis, lists and table cells. Pasted layout, source styling, embedded applications and exact rich-document fidelity are outside this subset.

### Occlusion transforms

Crop and rotation previews keep the new pixels in memory until Save. Reopening
the mask dialog uses the pending pixels. Cancel before saving drops them.
After media storage accepts a file, a failed note save can be retried with
the returned filename. Media and note writes are separate operations. If
the editor is closed after a failed write, run Check Media to inspect unused
files. Never delete by filename alone because another note may share the file.
SQLite attempts to move abandoned crops to recoverable trash only when bytes, owner, references and version can be verified. Core and uncertain reports require manual inspection.
