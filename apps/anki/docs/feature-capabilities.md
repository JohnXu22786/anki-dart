# Flutter feature capability matrix

This matrix describes the Flutter app's collection/runtime boundaries. A
capability is determined by its connected backend and host adapter; it is not
inferred from the fact that a screen or protocol type exists.

| Feature | Status | Current behavior and dependency |
| --- | --- | --- |
| Deck review, note editing, scheduling, and collection changes | IMPLEMENTED | Core is the complete supported collection backend. SQLite supports the implemented local paths and keeps its existing behavior. |
| SQLite question, answer, and styling edits | IMPLEMENTED | The SQLite adapter persists these editable values. |
| SQLite template structure changes and stock restoration | REQUIRES_NATIVE | Add/remove/reorder, field insertion, and stock restore require Anki Core's note-type services. Unsupported controls are disabled and the editor explains the boundary. |
| AnkiWeb account and collection/media sync | REQUIRES_SERVER | The UI is enabled only when a connected Core sync service is available. Web has no Core backend today; connect the server-backed service before enabling it. |
| `.apkg` and `.colpkg` import | PARTIAL | Core hosts use Core import/export services and a host file adapter. Web's local SQLite importer accepts only bounded legacy-layout `.apkg` files with schema 18 collections and compatible Basic note types; it imports into the selected deck and stages media without overwriting existing files. `.colpkg`, newer layouts, unsupported note types, and incompatible templates are rejected. Limits: 64 MiB input, 2,048 entries, 128 MiB expanded archive, 64 KiB metadata, 64 MiB collection DB, 2 MiB media manifest, 16 MiB per media file, 100 note types, 200 fields/templates, 100,000 notes, 200,000 cards and 500,000 tags (10,000 per note). Note fields are at most 1 MiB per note; tags are at most 64 KiB per note; GUIDs are at most 256 bytes. Note-type/template protobufs and type/field names have 1 MiB/256-byte limits. Queried schema columns must be ordinary columns without defaults. Other hosts need Core and a file adapter. |
| CSV/TSV import | IMPLEMENTED | Native collections use Core. Local SQLite collections support bounded UTF-8 input with field mapping and duplicate handling. Each batch uses one deck and note type. Per-row deck or note-type directives and uneven rows are rejected before writing. |
| Shared deck download/search | REQUIRES_SERVER | AnkiWeb shared-deck discovery and download require the server API and a host download adapter. No placeholder success is reported. |
| SQLite database check, filtered-deck maintenance, and local export | IMPLEMENTED | These paths use the existing SQLite collection implementation. Core-only maintenance actions are gated by their provider/capability. |
| Statistics | PARTIAL | SQLite shows deck summaries, local calendar-day review totals and today's accuracy from graded answers. Core supplies filtered reports, card-count graphs and PDF data. |
| Media Check | PARTIAL | SQLite compares note-field references against stored media. Templates and CSS are excluded. Findings are read-only because apparently unused files may still be needed. Tagging and trash operations require Core. |
| Backup history | PARTIAL | Native Core restores staged backups from the profile directory. Web snapshots are local to the active origin and profile and exclude media. They cannot replace an external collection backup. |
| Saved Browser searches and editing | PARTIAL | Native saved searches use Core config. Existing-note conversion uses Core mapping. Image insertion and Image Occlusion editing require Core. |
| Platform file selection, secure sync auth, reminders, and notifications | PARTIAL | Host adapters provide these independently; the scheduled notification adapter currently delivers only on Android. Unsupported adapters report unavailability. |
| Other Core-only deck actions | NOT_IMPLEMENTED | `CollectionDeckPickerRepository.performAction` rejects unimplemented action kinds. Add an explicit Core service route before exposing one. |

`PARTIAL` means the feature works only through a subset of available host and
backend combinations. `REQUIRES_SERVER` and `REQUIRES_NATIVE` identify missing
dependencies rather than a frontend-only limitation. When the dependency is
connected, capability checks should enable the existing route; until then the
UI must explain the requirement and must not report a successful operation.
