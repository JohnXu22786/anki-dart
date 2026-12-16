# Unit 56 command, menu and preference gap table

`UNIT56_GAPS.tsv` is generated from the frozen [Unit 48 occurrence index](UNIT48_INVENTORY.tsv):

```sh
python3 tool/unit56.py
python3 tool/unit56.py --check
python3 -m unittest tool.test_unit56
```

The table retains all 128 command declarations and all 189 menu appearances.
Preference entries are deduplicated by key: the 289 indexed preference nodes
contain 237 keyed preferences after repeated keys are collapsed and keyless
containers are excluded. Repeated key source paths and occurrence numbers are
semicolon-separated in the row so de-duplication does not discard traceability.
`kind`, `source`, `occurrence`, and `identifier` form the source locator. A
menu row is an appearance, so its source occurrence remains distinct.

## Scope at 78b0c2df

Of 289 preference nodes, 39 are containers without keys and 250 have
keys. The table covers all 567 keyed or action occurrences in 554 rows.
Evidence columns are inspection starting points for the named area. The
classification and note narrow the claim to a specific route. An unverified
row is outstanding work, even if an area has a test. A wired command has a
settings entry and a dispatcher, without a claim of device verification.
Missing bindings describe the reviewer dispatcher only. Review the preview
and board separately. Preserve this snapshot when updating later evidence.

## Deck picker dispatch

In apps/anki/lib/deck_picker_screen.dart lines 2658–2735, shortcut creation
and export have direct branches. Browsing, reminders, adding a note, rename,
subdeck creation, deletion, unbury, both filtered operations, custom study,
description and options have dedicated routes guarded by capabilities or
callbacks. Options distinguish filtered and ordinary decks. The final
performAction fallback is reachable if a required provider is absent.
CollectionDeckPickerRepository in deck_picker_repository.dart implements
specialized providers and only handles rebuild and empty in the generic
method. An UnsupportedError there alone does not establish a missing menu.
Test each host callback independently before expanding that fallback.
