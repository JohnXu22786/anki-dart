# Unit 89: review reminders

Audit scope: reminder threshold, permission, local-time behavior, duplicate
delivery, notification taps, disable/delete, profile changes, restart recovery,
and behavior when the application is closed. Relevant AnkiDroid source
locators are Unit 75/76 reminder settings and scheduling actions. This audit
records the current Flutter implementation in `apps/anki`; it does not claim
that every host can run background notification work.

## Shared policy

Reminder definitions are stored per profile and scope in the shared Dart
`ReviewReminderService`. A reminder has a local wall-clock time, a global or
deck scope, a minimum due-card threshold, an enabled flag, and an option to
suppress delivery after reviews that day. The evaluator uses `dueTotal >=
threshold`; global counts sum top-level aggregate nodes once, while a deck
reminder uses that deck's aggregate count. Review suppression queries the
selected deck ID for a deck reminder. Missing decks and backend/query errors
are non-delivery outcomes, never successful notifications.

Scheduling, cancellation, and delivery use a per-profile/reminder lock and a
persistent generation number. A reschedule or cancel advances the generation,
so delayed callbacks from an earlier configuration become stale. Delivery
checks the active profile, saved enabled reminder, generation, permission,
threshold, review-suppression rule, occurrence, and the stored delivery
markers. A delivered generation/occurrence and a per-local-day marker prevent
repeats across process restart. The day history is bounded to 14 entries.

## Platform behavior and limits

| Host | Trigger and evaluation | Permission and limitations |
|---|---|---|
| Android | AlarmManager callback evaluates the current profile and Core collection at firing time. | Requests notification permission through the Android adapter. Exact-alarm and notification permission may differ; permission revocation blocks delivery. Background evaluation retries when Core is busy or unavailable. |
| iOS/macOS | Native repeating local alerts are scheduled for simple global reminders. Rules requiring collection data are evaluated when the app is foregrounded. | Uses the system notification permission. Zone changes refresh the schedule. Darwin alerts may appear while the app is closed without current due-count evaluation; foreground reconciliation marks elapsed occurrences consumed to avoid a second alert. |
| Web | Foreground polling evaluates the shared policy and can post a browser notification through an active service worker or the page Notification API. | Requires browser support and user permission. No timer runs while the page is closed; closed-browser delivery is not promised. Web notifications have no registered click handler, so tap routing is unsupported. |
| Linux/Windows | Reminder settings remain stored and collection-backed evaluation runs while the app is open. The notification plugin can show a foreground notification, but the adapter schedules no background alarm. | The adapter treats these hosts as supported for foreground notification display. It does not claim closed-app delivery. |
| Fuchsia/other unsupported hosts | Reminder settings can be stored, but the adapter rejects scheduling; without a generation/trigger, the foreground evaluator skips the reminder. | Notification scheduling and delivery are unsupported. The app reports the unavailable capability rather than claiming an alarm exists. |

All hosts use the same persisted reminder schema, threshold, suppression,
generation, and per-day deduplication rules. The operating-system trigger is a
host boundary because Flutter has no portable background alarm API. Web's
service-worker API is used when available; no platform-specific fork of the
reminder policy is maintained.

## Lifecycle, permission, and tap handling

Startup and profile switching reconcile the OS alarms against the active
profile's stored reminders. Outgoing profile alarms are cancelled, incoming
enabled reminders are scheduled, and unsupported reminders remain saved. The
foreground checker runs on resume and once per minute while active; it checks
only the open active collection. A profile switch persists the new active
profile before reconciliation, so a callback for the old profile is rejected.

An enabled reminder is persisted before permission/scheduling is attempted.
On the initial save, denied permission leaves it saved and unscheduled;
permission recovery is a user-initiated retry from the reminder screen. A
refusal does not automatically prompt again. Startup/profile reconciliation
may reschedule an enabled Android alarm without prompting; Android checks
delivery permission before posting, so an alarm can exist while delivery is
blocked. Disabling or deleting cancels the alarm and increments its
generation. If delete persistence fails after cancellation, the service tries
to restore the alarm for the still-persisted reminder. Native tap payloads are
held until routing is available, checked for valid syntax and a known profile,
and may switch to that profile before opening its deck picker. The tap handler
does not verify that the reminder still exists or is enabled. Web notifications
do not register a click handler, so tap routing is unsupported.

## Verification evidence

- `apps/anki/test/review_reminder_background_test.dart` covers due-count
  aggregation, exact threshold boundaries, review suppression, local-calendar
  rollover across DST, stale generations, delivery deduplication, and evaluator
  behavior.
- `apps/anki/test/review_reminder_service_test.dart` covers persistence,
  denial and permission retry, schedule/cancel, profile reconciliation,
  restart, operation serialization, and restoration after persistence errors.
- `apps/anki/test/review_reminder_tap_routing_test.dart` covers tap payload
  handling and routing, including cold-start pending payloads.
- `apps/anki/lib/review_reminder_notifications.dart` implements local-zone
  scheduling; `review_reminder_background.dart` evaluates the shared rules;
  `startup_shell.dart` performs lifecycle and profile reconciliation.

Focused command: `cd apps/anki && flutter test test/review_reminder_background_test.dart test/review_reminder_service_test.dart test/review_reminder_tap_routing_test.dart`.

## Remaining limitations

- A closed browser cannot run the foreground evaluator; browser delivery while
  closed is unsupported and intentionally not promised.
- iOS/macOS native repeating alerts cannot inspect collection state while the
  app is closed. Due-count threshold and review suppression are therefore
  rechecked in foreground for the collection-aware reminder cases; simple
  unconditional system alerts are subject to the OS trigger behavior.
- Linux and Windows can show foreground notifications, but do not schedule
  OS-level background alarms. Fuchsia is explicitly unsupported and must
  continue to expose the adapter's unavailable message.
- OS notification permission can be revoked after scheduling. Android checks
  delivery permission before posting and foreground/profile reconciliation
  realigns schedules; system-level delivery already handed to iOS/macOS is
  subject to the OS and cannot be recalled reliably after it appears.
