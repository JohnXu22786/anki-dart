# Unit 76: decks, study options, and filtered decks

Audit scope: Unit 72 deck-picker and study-options locators in the pinned
AnkiDroid source. The Flutter UI and the Core/SQLite collection adapters are
shared across native and desktop targets; Web uses the same UI but collection
operations depend on its available backend/server capability.

## Locator groups and current routes

| Unit 72 source locators | Flutter route | State and evidence |
|---|---|---|
| `DeckPicker.kt` deck list, deck menu, selected deck, toolbar actions; `DeckPickerContextMenu.kt`; `DeckPickerMenuContentProvider.kt` | `apps/anki/lib/deck_picker_screen.dart`: `_actionsFor`, `_showDeckActions`, `_requestDecks`, `_reload`; `deck_picker_repository.dart`: `loadDecks`, selection and mutation providers | Hierarchical tree and filtering use shared `DeckNode`/`DeckFilters` contracts. Filtered-only maintenance, normal-deck custom study/description/subdeck actions, buried-card unbury, and reminder availability are conditional. Exact `Int64` IDs flow through action fallback and dedicated providers, including filtered maintenance on Web. Covered by the deck picker widget suite, including deeply nested narrow layouts and exact wide IDs. |
| `DeckPickerFloatingActionMenu.kt`, create/rename/subdeck menu actions | `deck_picker_screen.dart`: `_openSharedDecks`, `_createDeck`, `_createSubdeck`, `_renameDeck`; repository providers | Shared-deck download routes to catalog/import flow; regular and filtered deck creation use distinct typed requests. Rename validates and reloads. If package-import capability is absent, the shared-deck entry is hidden; if invoked without a configured file/catalog route, the flow explains the unmet capability rather than reporting success. |
| `study_options_fragment.xml` `action_rebuild`, `action_empty`, `action_custom_study`, `action_deck_or_study_options`, `action_schedule_reminders`, `action_unbury` | `deck_picker_screen.dart`: filtered deck menu -> rebuild/empty; normal deck menu -> `_customStudy` / `_editDeckOptions`; filtered options -> `FilteredDeckEditorProvider`; conditionals in `_actionsFor` | The source menu location is not a separate Flutter screen: equivalent deck context actions are wired on the shared deck picker. Custom study forwards the chosen state/count/tags and exact deck. Deck options save daily limits, preset/scheduler settings via collection-backed providers. Filtered options preserve search, order, limit, reschedule, and allow-empty values in typed requests. Empty is shown for filtered decks, unbury for any deck projected with buried cards, and reminders only when `scheduleRemindersEnabled` is true. If an action reaches the final generic fallback, filtered rebuild/empty are explicitly supported on Core and SQLite; other action kinds rejected there return an error, never placeholder success. Export has a separate explicit unsupported error when its provider is missing. |
| Core filtered-deck rebuild/empty scheduler operations | `CollectionDeckPickerRepository.performAction`, `rebuildFilteredDeck`, `emptyFilteredDeck` | Core invokes the explicit scheduler service methods with `Int64` IDs; SQLite invokes its storage implementations. Mutations refresh collection undo status; UI refreshes deck data after the operation. No generic success fallback is used. |

## Concrete unsupported or host-dependent branches

- `CollectionDeckPickerRepository.performAction` deliberately rejects action
  kinds without a dedicated Core service route. Only filtered-deck rebuild and
  empty are accepted there. Add a new route before exposing another Core
  action; do not map unrelated actions to a placeholder success.
- SQLite has the same explicit rejection for unimplemented generic action
  kinds. Existing typed providers (deck CRUD/options/custom study) are routed
  independently and must remain available.
- Shared-deck catalog access and package/file selection depend on host file
  and server support. A Web deployment without the configured capability
  cannot provide the same offline catalog flow; the UI reports the limitation.
- Unit 72 records the native deck-picker home-screen widget as a system
  receiver/configuration activity. Flutter has no portable system-widget API;
  this remains Android-host-specific and is not a deck-tree/menu parity gap.
- Reviewer study-options menu locators (`reviewer.xml` / `congrats.xml`) are
  separate from the deck-picker Unit 76 surface. A default Reviewer menu route
  is not inferred from the matching deck-options editor; custom button and
  host-specific actions require their own capability evidence.

## Verification

`flutter test test/deck_picker_screen_test.dart test/deck_picker_core_repository_test.dart`
passes. Coverage includes parent/filtered menu availability, filtered empty
refresh/undo/redo, custom-study choices, exact deck IDs, option flows, and
narrow nested deck layout. Filtered rebuild/empty keep exact `Int64` IDs above
JavaScript's safe integer range through the Core service request.
