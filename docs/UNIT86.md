# Import and export coverage

This app currently supports these local interchange paths:

| Format | Import | Export | Behavior and limits |
| --- | --- | --- | --- |
| `.apkg` | Yes, via pinned Anki Core | Yes, deck or collection package | Core owns package validation and import semantics. Deck package import merges notes into the active collection; it does not replace the collection. |
| `.colpkg` | Yes, via pinned Anki Core | Yes, full collection | Import replaces the active collection. The flow closes and reopens the active collection around Core's package import; on failure it attempts to reopen the prior active path. A backup is not silently substituted for explicit replacement. |
| `.csv`, `.tsv` | Yes, through the preview and mapping flow | Yes, notes or cards as text | Import preview cancellation returns without calling Core's CSV import. The caller must approve the mapped metadata before import. |
| `.txt` | Picker recognizes it; import is unsupported | No text export | Core's pinned import service does not expose the text import path used by desktop Anki. |

The picker accepts only these extensions and passes a single-use byte stream
without retaining the platform URI. Staging checks that the received byte count
matches the picker's declared size. A truncated or overlong stream fails before
Core receives a package. CSV/TSV input is staged without the APKG decoder's
64 MiB archive limit because Core's CSV service accepts larger text files.

The local SQLite APKG decoder separately bounds archives to 64 MiB, expanded
content to 128 MiB, media entries to 16 MiB each, and the number of entries.
That decoder is available to the portable storage implementation; the app's
Core-backed import path delegates archive parsing to Core. Imported local media
uses collision-safe staging and rollback in the SQLite implementation. Core
owns validation and rollback for Core-backed package imports.

Scheduling, review history, collection replacement, and note merge are not
interchangeable options. Deck package import uses Core's merge behavior;
collection package import is a whole-collection replacement. The export dialog
exposes scheduling, media, legacy compatibility, HTML, tags, GUID, deck name,
notetype name, and deck config options where applicable. Text exports preserve
GUID and tags only when selected. The app does not currently implement a
standalone `.txt` importer or a deck-download-link workflow.
