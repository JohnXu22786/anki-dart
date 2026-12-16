# Unit 90: system integration and permissions

This audit compares the Android integration surface in AnkiDroid's
`AnkiDroid/src/main/AndroidManifest.xml` with the Flutter application under
`apps/anki`. The shared Flutter routes are the default wherever an operation
can be expressed without Android APIs. OS entry points stay in the Android
runner and pass narrow, validated launch data to those routes.

## Entry point inventory

| AnkiDroid manifest capability | Current Flutter route / status | Platform boundary and input policy |
|---|---|---|
| `IntentHandler`: launcher, `VIEW`, sync, URI and send intents | Flutter manifest exposes launcher only. The native `MainActivity` accepts an explicit `ACTION_VIEW` plus `deckId` extra through `ReviewDeckIntentContract`, and delivers it via the `net.anki/shortcuts` channel to `deck_shortcut_host.dart`; `lib/src/review_deck_destination.dart` models the shared destination. `browser_launch_options.dart` parses the `search` parameter of the `anki://x-callback-url/browser` deep link but no Android activity filter currently delivers it. No external sync or generic SEND handler is wired. | The existing signed Long contract preserves exact IDs. Wrong-type extras are rejected without defaulting to zero. The Dart channel accepts canonical signed decimal strings only. Browser deep-link parsing is reusable; Android URI/action/MIME delivery remains absent. |
| `IntentHandler2` and instant note editor: `CREATE_FLASHCARD`, `SEND`, and `VIEW` | No matching inbound platform handler found. AnkiDroid also has a separate exported instant-note editor for `SEND text/plain`. The shared note editor and deck picker import flow cover in-app authoring/import, not external dispatch. | Record external authoring/share dispatch as unsupported; don't parse arbitrary external text as commands or silently open unknown URI targets. |
| Reviewer/browser `VIEW` deep links and `PROCESS_TEXT` | Upstream `CardBrowserDeepLink` alias accepts `anki://x-callback-url/browser`. Both context-menu aliases declare `PROCESS_TEXT` with `text/plain`, but `CardBrowserContextMenuAction` is disabled by default; the enabled `AnkiCardContextMenuAction` targets `IntentHandler2`. Shared `browser_launch_options.dart` projects deep-link search, JS search, card ID, and process-text input to a browser launch option. Flutter's `<queries>` `PROCESS_TEXT` entry only makes compatible apps visible; it does not register Anki as a receiver. | Shared parsing/projection exists, Android delivery/navigation adapter does not. Validate URI scheme/host/path and external ID values in the host before navigation. These upstream context-menu actions are not currently available from Flutter. |
| Android share receivers / incoming files | Shared `import_file.dart` uses file-picker adapters; `deck_picker_screen.dart` routes selected files and shared text through the importer. `text_export_delivery.dart` handles outgoing sharing on supported hosts. | Android `ACTION_SEND` integration is missing. File picking and exported sharing are available through plugins where supported; Web/iOS cannot receive an Android intent. Preserve user-selected URI grants and avoid filesystem-wide access. |
| Clipboard receiver and notification snooze service | AnkiDroid has a non-exported clipboard-copy receiver and separate notification and snooze receivers. Flutter has no matching clipboard receiver or dedicated notification snooze receiver in its source manifest. | Clipboard and notification actions remain host-specific and unimplemented in Flutter; keep them separate from external share/import and reminder firing. |
| Manage-space activity, media mount/eject receiver, `CardContentProvider`, and `FileProvider` | AnkiDroid has a system manage-space activity and a grant-based `FileProvider`; its separately exported `CardContentProvider` exposes the `${applicationId}.flashcards` cross-app database interface. It also handles media mount/eject. Flutter has no direct equivalents in its source manifest or shared routes; file selection/import is provided by `import_file.dart`. Plugin manifests may contribute providers in the merged build. | Manage-space and media notifications are Android-only and unimplemented. Scoped URI grants are distinct from broad filesystem access; neither provider has an app-owned equivalent. Do not add broad storage or cross-app database access without a scoped use case and access-control tests; inspect merged manifest when assessing plugin providers. |
| Widgets: add note, deck picker, card analysis; config activities; small widget/update service; widget permission receiver | Shared screens in `deck_picker_screen.dart`; Android `AndroidHomeWidgets.kt` translates widget extras into a finite launch contract. `android_home_widgets.dart` consumes channel launch events. `HomeWidgetLaunch.fromIntent` allowlists actions and rejects nonpositive deck IDs; the launcher falls back to deck picker before constructing a target without a configured deck. The receiver rejects malformed row identities and mismatched deck IDs. Flutter manifest registers three providers and deck-picker/card-analysis config activities. AnkiDroid's small widget, update service, and `WidgetPermissionReceiver` have no equivalents here. | Widget UI and receiver lifecycle are Android-only; supported destinations and app screens are shared. Keep the action allowlist and positive deck-ID validation. The native host passes through `profileId`. Flutter startup rejects a different active profile. Exported widget receivers require `BIND_APPWIDGET`. The small widget and permission/update entry points remain unsupported. |
| Widget rollover and reminder notification/snooze/boot receivers | Shared reminder scheduling/service model in `review_reminder_service.dart`; Android reminder alarm/boot adapters are in `ReviewReminderAlarmReceiver.kt`. AnkiDroid separately registers notification and snooze service receivers. `AnkiHomeWidgetBootReceiver` handles widget refresh/rollover on boot, package replacement, and time/timezone changes. `MainActivity` also reads a reminder tap payload extra on launch. | Alarm/boot receivers are non-exported and validate action/payload before processing. The activity requires the reminder action, canonical profile and signed reminder ID, and matching URI. These checks validate format, not sender identity. Flutter has no dedicated snooze receiver. Widget time-change refresh remains separate from reminder scheduling. |
| Notification, exact alarm, boot, wake lock permissions | `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`, and `WAKE_LOCK` are limited Android manifest declarations supporting reminders/widgets. | Keep permissions scoped to implemented features and request runtime notification permission at the feature boundary. Do not broaden storage or network permissions. |
| Other upstream permissions: vibrate, network state, audio settings, package size, foreground service | AnkiDroid also declares `VIBRATE`, `ACCESS_NETWORK_STATE`, `MODIFY_AUDIO_SETTINGS`, `GET_PACKAGE_SIZE` (max SDK 25), and `FOREGROUND_SERVICE`. These are absent from `apps/anki/android/app/src/main/AndroidManifest.xml`. Plugin manifests may contribute permissions to the final merged Android manifest; the source manifest alone does not establish the merged result. | Do not add them based only on upstream parity. Add only if an implemented feature requires them and verify the merged manifest for that build. |
| Network, foreground sync, battery exemption, broad storage, database permission, permission-usage screen | Flutter declares `INTERNET` for sync; it does not declare `FOREGROUND_SERVICE_DATA_SYNC`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, `MANAGE_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, or AnkiDroid's custom dangerous database permission. Its manifest also lacks the permission-usage explanation activity. | Foreground data sync and Android battery exemption are not implemented here. Broad/all-files access and cross-app database access are deliberately excluded; use the scoped file picker/importer instead. Do not add these permissions without a specific feature, user-facing rationale, and scoped tests. |
| Audio capture | `RECORD_AUDIO` declared for the shared voice recording feature (`reviewer_voice_recording.dart`) with platform-specific file stores. Upstream marks microphone hardware optional; the Flutter source manifest does not. | Permission is feature-specific. Request only when recording starts; never during app startup or card opening. Verify merged manifest retains optional microphone hardware so Play does not infer a hardware requirement. Unsupported targets use their stub. |
| Plugins and Flutter system text processing | Flutter embedding/plugin registration metadata and `queries` for `PROCESS_TEXT` and TTS service. AnkiDroid additionally queries browsable HTTP/HTTPS handlers and `android.speech.RecognitionService`; these queries are absent from the Flutter source manifest. Flutter plugins in `pubspec.yaml` provide file picker, share, notifications, and platform adapters. | Plugin API remains shared behind host implementations. Keep package visibility queries narrowly scoped to the exact actions/types used. Add the missing queries only when an implemented feature needs them. Do not add implicit intent or script execution surfaces. |

## Results and remaining work

Shared functionality is already used for file selection/import, outgoing
sharing, study/navigation destinations, reminders, recording, and widget
destination screens. Android-only widgets, pinned shortcuts, alarms, plugin
registration, and system permission prompts correctly stay in the runner.

The principal parity gap is inbound Android integration: generic external AnkiDroid
`VIEW` URI (excluding the supported explicit deck shortcut), `SEND`, `CREATE_FLASHCARD`, sync, and file URI deliveries have no
validated Flutter equivalent. This unit documents that gap rather than
adding a permissive exported handler with no complete consumer. A follow-up
can add an explicit typed intent contract, URI-grant handling, lifecycle-safe
initial/new-intent delivery, and tests for valid, malformed, unsupported, and
repeated deliveries. Until then these external entry points are unsupported;
use the in-app importer, shared-deck browser, or normal deck/reviewer routes.

No additional Android storage, network, or script permissions are needed for
the supported routes audited here. `MainActivity`'s existing channel inputs
must remain typed and allowlisted; widget launch parsing already rejects
unknown actions and invalid identifiers.

## Card script boundary

The Flutter plugin registry is separate from the preview document bridge in
`apps/anki/lib/previewer_javascript.dart`. The latter does not expose the
AnkiDroid JavaScript API, reviewer grading, or native collection methods.
Browser preview recognizes show-answer URLs by scheme and path or host,
and audio playback through a local decimal track index in a playsound URL.
Malformed or unknown commands return null. The preview checks the active
document identity on callbacks, so an old card side cannot control the next.
The template editor supplies a no-op command handler. Use the built-in
answer and replay controls and reviewer key bindings for equivalent actions.
Previewing untrusted scripts is not safe merely because the bridge is limited.
See `apps/anki/test/previewer_javascript_test.dart` for command parsing.
