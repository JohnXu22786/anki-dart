# Selected browser operations

Select rows and open the selected-card menu. Due date, rating and literal replacement retain their existing limits. The additional Core commands use one collection operation per confirmation. Move targets normal decks, reset uses browser context and logs the change, and reposition accepts new cards only, starting at the entered position with step one, without shifting other cards. Order is ascending card ID. Add or remove takes a single tag. Removal includes child tags. Note type changes require notes mode, one source type and a different destination. Confirm the field/template mapping before applying. The preview counts affected cards including siblings for note-level changes and distinct notes, not the number of cards that a conversion will create.

Selected JSON export on both backends contains note IDs as strings, GUIDs, note type IDs, fields and tags. It omits media, history, schema and scheduling. Use a collection package for a complete backup. The file picker is host dependent.

The browser revalidates the selected rows and the captured snapshots before Core mutations. Requests are single-use. No loop of individual writes is used to simulate Core undo. SQLite lacks equivalent batch operations for reset, reposition, move, tag and type conversion. These menu entries require Core. Existing single-note editing remains available.
