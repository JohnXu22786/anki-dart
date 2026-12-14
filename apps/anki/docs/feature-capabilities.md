# Flutter feature capability matrix

This matrix describes the Flutter app's collection/runtime boundaries. A
capability is determined by its connected backend and host adapter; it is not
inferred from the fact that a screen or protocol type exists.

| Feature | Status | Current behavior and dependency |
| --- | --- | --- |
| Deck review, note editing, scheduling, and collection changes | IMPLEMENTED | Core is the complete supported collection backend. SQLite supports the implemented local paths and keeps its existing behavior. |
| SQLite question, answer, and styling edits | IMPLEMENTED | The SQLite adapter persists these editable values. |
| Card template editing and preview | PARTIAL | Both backends can edit question, answer, and styling text and preview using a sample note of the selected type when available. Native Core also provides template add/remove/reorder, field insertion, and stock restore. |
| AnkiWeb account and collection/media sync | REQUIRES_SERVER | The UI is enabled only when a connected Core sync service is available. Web has no Core backend today; connect the server-backed service before enabling it. |
| `.apkg` and `.colpkg` import | PARTIAL | Core hosts use Core import/export services and a host file adapter. Web's local SQLite importer accepts only bounded legacy-layout `.apkg` files with schema 18 collections and compatible Basic note types; it imports into the selected deck and stages media without overwriting existing files. `.colpkg`, newer layouts, unsupported note types, and incompatible templates are rejected. Limits: 64 MiB input, 2,048 entries, 128 MiB expanded archive, 64 KiB metadata, 64 MiB collection DB, 2 MiB media manifest, 16 MiB per media file, 100 note types, 200 fields/templates, 100,000 notes, 200,000 cards and 500,000 tags (10,000 per note). Note fields are at most 1 MiB per note; tags are at most 64 KiB per note; GUIDs are at most 256 bytes. Note-type/template protobufs and type/field names have 1 MiB/256-byte limits. Queried schema columns must be ordinary columns without defaults. Other hosts need Core and a file adapter. |
| CSV/TSV import | IMPLEMENTED | Native collections use Core. Local SQLite collections support bounded UTF-8 input with field mapping and duplicate handling. Each batch uses one deck and note type. Per-row deck or note-type directives and uneven rows are rejected before writing. |
| Shared deck download/search | REQUIRES_SERVER | AnkiWeb shared-deck discovery and download require the server API and a host download adapter. No placeholder success is reported. |
| SQLite database check, filtered-deck maintenance, and local export | IMPLEMENTED | These paths use the existing SQLite collection implementation. Core-only maintenance actions are gated by their provider/capability. |
| Statistics | PARTIAL | SQLite shows deck summaries, local calendar-day review totals and today's accuracy from graded answers. Core supplies filtered reports, card-count graphs and PDF data. |
| Media Check | PARTIAL | The local report checks note fields and static template/CSS references against stored media. Dynamic references can be missed, so an apparently unused file may still be needed. On SQLite the report is read-only; tagging and moving files to trash are native Core operations. |
| Backup history and portable backup | PARTIAL | Native Core creates and restores profile backups. Web also supports portable `.ankibackup` files: one unencrypted file containing the SQLite collection and media, limited to 128 MiB in total. Web snapshots remain local to the active origin and profile and exclude media. The portable file can restore a fresh browser profile and is specific to this app. |
| Saved Browser searches and note editing | PARTIAL | Saved searches can be created and run from the Browser; search runs on Enter or the search button. Native saved searches use Core config. Core suggests field and card mappings for existing-note conversion. Users can revise them and must confirm discarded data. SQLite disables conversion. Image insertion requires native Core media services. |
| Image Occlusion editing | REQUIRES_NATIVE | The rectangular visual editor uses native Core services through the shared Flutter UI. It is unavailable with the SQLite backend; no other mask shapes are supported. |
| Platform file selection, secure sync auth, reminders, and notifications | PARTIAL | Host adapters provide these independently; the scheduled notification adapter currently delivers only on Android. Unsupported adapters report unavailability. |
| Other Core-only deck actions | NOT_IMPLEMENTED | `CollectionDeckPickerRepository.performAction` rejects unimplemented action kinds. Add an explicit Core service route before exposing one. |

`PARTIAL` means the feature works only through a subset of available host and
backend combinations. `REQUIRES_SERVER` and `REQUIRES_NATIVE` identify missing
dependencies rather than a frontend-only limitation. When the dependency is
connected, capability checks should enable the existing route; until then the
UI must explain the requirement and must not report a successful operation.
