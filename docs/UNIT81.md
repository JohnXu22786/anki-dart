# Shared editor coverage

The new-note editor creates another draft after a successful commit. Field values are copied only when both schemas mark the field sticky, the labels and order match, and the deck, note type and collection instance are unchanged. The editor does not copy occlusion masks, pending media, tags or committed note IDs into the next draft. Anki note type metadata determines stickiness.

Change selected text → Formatting toolbar exposes bold, italic, underline and single-operation undo in a horizontally scrollable row. The editor stores Anki HTML. Protected markup, sound references, occlusion fields and active IME composition cannot be formatted. Standard Flutter text editing handles clipboard input. Image insertion uses the existing media port. Automatic PNG conversion from platform clipboards is not provided.

Duplicate as new note creates an unsaved copy. Review existing conversion and loss confirmation coverage in note_editor_screen_test.dart, and the Core and SQLite collection note editor tests. Field mapping, note type management and card-template removal remain distinct actions. This unit does not claim new backend conversion support.
