# Reviewer command overlay

The historical inventory records AnkiDroid ViewerAction parent menus as
menu-only. The shared reviewer exposes FLAG_MENU, BURY_MENU and SUSPEND_MENU
through its tools, controls, user slots and binding_NAME preferences.
No default shortcuts are replaced. Menu color choices set a flag while
direct toggle commands keep their prior behavior. UNSET_FLAG clears it.
Card and note actions dispatch through the current controller. The note
bury choice needs the collection-backed controller. No scripts are enabled.

The reviewer widget tests exercise stored key bindings, cancellation,
explicit flag choice, card burial and suspension of a note. Default command
tests check all three new entries remain unbound.
