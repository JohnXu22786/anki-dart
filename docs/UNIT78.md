# Preview and whiteboard

CardBrowserPreviewScreen uses preview.* shortcut assignments and previewPin.* for navigation, flip, back-only mode, edit, flag, mark and replay. Preview does not submit a scheduling answer. Its key map is independent of review and drawing.

In reviewer controls, assign a key under Whiteboard. The four AnkiDroid binding_whiteboard_* actions TOGGLE_ERASER, UNDO, REDO and CLEAR use board.<key> in reviewControlsV1. These are manual mappings, not an import of Android key codes. An assigned board key takes precedence over a review key only during drawing. Reassigning a key asks for confirmation. A held key cannot repeatedly undo. Editable fields and active strokes suppress board shortcuts.

Use Stroke width for a pen size and Toolbar position for bottom, physical left or physical right. These controls are local to the current drawing. The drawing survives flipping and is reset on card transition. Normalized points map to the available canvas. PNG delivery uses the existing save adapter. Cancelling or failing a save keeps the strokes.
