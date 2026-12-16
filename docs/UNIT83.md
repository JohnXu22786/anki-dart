# Image occlusion transforms

Transform image rotates clockwise, flips horizontally or vertically, and crops to the pixel-aligned union of all masks. Frame and mask geometry travel together through undo and redo. Groups and source ordinals are preserved. Crop never intentionally drops a mask. The existing keyboard shortcuts continue to edit the selected mask.

Confirming a changed frame creates a new PNG through the shared editor media port. The original media is retained for other notes. Cancelling the mask dialog writes nothing. Cancelling the note after staging can leave unreferenced media for the media checker. The editor does not delete a file that may be shared.

Transforms require writable media. Text labels cannot represent rotation or reflection in the interchange format, so transforms are disabled for a frame containing labels. Animated images and outputs over 20 megapixels or 20 MiB cannot be committed through this path. Unsupported mask syntax remains read-only. Reopen the saved note to edit the resulting mask coordinates against the new image.
