# Reviewer routes

The tools menu, toolbar selector, key bindings and gesture overrides use the same ViewerCommand dispatch for Browse, Statistics, Deck options and Reset progress. New values are appended to avoid changing existing ordinals. Browse passes the active deck and card. If a Dart target cannot represent the card as an exact int, the route uses a decimal card query. Editing and returning goes through the review session refresh path.

Reset affects one card, restores its new-card position if present, resets counts and logs the change. The native implementation uses ScheduleCardsAsNew in reviewer context with snapshot validation and Core undo. The SQLite path stays unavailable pending equivalent position, history and memory handling. No due-date substitution is used.

AnkiDroid 2.25.3 Reviewer.kt implements user actions 1–9 as template JavaScript calls. The Flutter reviewer renders content without a template script runtime. The nine numbered slots can instead be assigned to shared commands in Quick actions, without recursive aliases. Template-defined callbacks remain unsupported. Use the shared custom toolbar and shortcut selector for supported commands. The app does not execute arbitrary card scripts.
