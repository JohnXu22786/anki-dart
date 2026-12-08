# Unit 3 global Preferences source matrix

## Audit basis and count

Source is the pinned AnkiDroid checkout `/workspace/anki-android-upstream` at
`d9bf072f814a0c37d30a694192593b31ff2df875`. The audit covered
`PreferencesActivity`, `preference_headers.xml`, root/advanced/accessibility
fragments, `10-preferences.xml`, and all visible nested preference XMLs.
`preference_headers.xml` exposes 13 user-visible destinations: General, Reviewer
options, Reviewing, Sync, Notifications, Review reminders, Appearance, Switch
Profile, Controls, Accessibility, Backups, Advanced, and About. The hidden
Developer destination is excluded.

The ten root preference XMLs contain 100 `android:key` occurrences (counts per
destination: 10, 13, 5, 9, 4, 18, 6, 10, 6, 19). The four nested XMLs contain
110 occurrences: Reviewer control bindings 57, Previewer control bindings 14,
custom Reviewer buttons 36, custom sync server 3. These counts include screen,
category and link rows; repeated keys such as `showProgress` are repeated source
occurrences. Review reminders, Switch Profile and About are code-backed routes
and have no keyed preference XML. Controls' 71 binding rows, Appearance's 36
custom-button rows, and Sync's 3 custom-server rows are included below.

Classifications: **Flutter now** is a control in the new shared route and has a
live consumer; **feature dependency** is a documented source setting whose
consumer/route belongs to another unit and is not exposed as a dead toggle;
**Core-owned** must continue through Anki Core/Deck Options; **Android host** is
owned by Android APIs or an Android-only surface. Where no consumer exists in
the current Flutter app, the named dependency is a gap, not a claimed
implementation.

## Destination matrix

| Source destination | Source preference keys and classification |
|---|---|
| General | `language` — **Flutter now**, app-wide `SharedPreferencesAsync` string storing the selected BCP-47 tag (empty means system); applied as `MaterialApp.locale`, unsupported legacy tags are preserved unless explicitly changed. `generalScreen` is only a screen key. `reportErrorMode`, `analytics_opt_in_v2` — **Android host**, source error-reporting/analytics integrations are not present in Flutter. `gestureFullScreenNavigationDrawer`, `exitViaDoubleTapBack`, `anki_card_enable_external_context_menu`, `card_browser_enable_external_context_menu` — **Android host**, Android navigation/back/context-menu behavior. `pastePNG` — **feature dependency: Unit 10 Note Editor**. `useCurrent` — **Core-owned**, default deck for new notes is collection state, not a global app setting. |
| Reviewer options | `showAudioPlayButtons` — **Flutter now**, app-wide `SharedPreferencesAsync` bool; Reviewer replay control visibility consumes it. `showAnswerButtons` — **Flutter now**, app-wide bool; hides the entire answer area in both question and answer phases. `hideHardAndEasy` — **Flutter now**, app-wide bool; filters the Hard and Easy rating buttons when answer buttons are enabled. `newReviewerOptions`, `reviewerFrameStyle`, `reviewCategory`, `showAnswerFeedback`, `showProgress`, `reviewerMenuSettings`, `reviewerToolbarPosition`, `showEstimates` — **feature dependency: Unit 5 Reviewer session/rendering**; no corresponding renderer/state consumer is wired in the current Reviewer. `hideSystemBars`, `ignoreDisplayCutout` — **Android host** system UI/window inset behavior. `newReviewerOptions` and the `reviewCategory` row are source grouping/behavior selectors; no unsupported Flutter toggle is exposed. |
| Reviewing | `reviewingScreen` is a screen key. `dayOffset`, `learnCutoff`, `timeLimit` — **Core-owned**, scheduler/collection preferences remain in collection/Core contracts (Deck Options where applicable). `keepScreenOn` — **Android host**, window power management. |
| Sync | `syncScreen`, `syncAccount`, `syncFetchMedia`, `automaticSyncMode`, `showSyncStatusBadge`, `allowMetered`, `syncIoTimeoutSecs`, `one_way_sync`, `custom_sync_server_link`, `customSyncServerScreen`, `syncBaseUrl`, `customSyncCertificate` — **feature dependency: Unit 13 Sync/account route and host transport**. The app has no sync engine/account flow to consume these, so no inert settings are added. Android client certificate selection also needs the Unit 13 host adapter. |
| Notifications | `notificationsScreen`, `minimumCardsDueForNotification`, `widgetVibrate`, `widgetBlink` — **Android host**, these keys configure the Android home-screen widget/provider, not the Unit 15 app reminder scheduler. No Flutter widget consumer exists. Unit 15 Review reminders is already a separate user-visible destination and retains its profile-scoped `ReviewReminderService` settings; no duplicate global control is added. |
| Review reminders | No root keyed XML preferences. **Flutter now (existing Unit 15 route)** owns the reminder destinations and profile-scoped persisted schedule. `ReviewReminderService` stores settings under `anki.review-reminders.<profile-id>.<scope>` with the per-profile `anki.review-reminders.<profile-id>.scopes` index; this is distinct from the app-wide preference keys in this PR. |
| Appearance | `appTheme` — **Flutter now**, app-wide `SharedPreferencesAsync` string with exact AnkiDroid values `'0'` system, `'1'` light, `'2'` dark; restored by `AppRouter` into `MaterialApp.themeMode`. `appearance_preference_group`, `studyScreenAppearance` are grouping keys. `centerVertically` — **Flutter now**, app-wide bool consumed by the Reviewer card layout. `answerButtonPosition` — **Flutter now**, app-wide `top`/`bottom`/`none` selection controls Reviewer answer-area placement. `showTopbar` — **Flutter now**, app-wide bool hides the Reviewer toolbar while leaving its close action reachable. `dayTheme`, `nightTheme`, `deckPickerBackground`, `showProgress`, `showETA`, `showDeckTitle` — **feature dependency: Unit 6 Reviewer rendering / shared appearance** (no mapped renderer consumer is currently wired). `fullscreenMode` — **Android host**, source controls immersive system bars/window layout. `removeWallPaper` — **feature dependency: Unit 6 shared Appearance**; this source action removes the custom wallpaper, but Flutter currently has no wallpaper/background image consumer or setting. The exact source key is retained here although its UI title is “Remove wallpaper image.” `showEstimates` duplicates the Reviewer options source key and is also **Unit 5 Reviewer rendering**. `showAudioPlayButtons` is **Flutter now**, shared with Reviewer options. `card_browser_show_media_filenames` — **Flutter now**, app-wide bool consumed by Browser question/answer field projection (default false). `custom_buttons_link`, `appBarButtonsScreen`, `reset_custom_buttons`, `customButtonUndo`, `customButtonRedo`, `customButtonScheduleCard`, `customButtonFlag`, `customButtonEditCard`, `customButtonTags`, `customButtonAddCard`, `customButtonReplay`, `customButtonCardInfo`, `customButtonPreviousCardInfo`, `customButtonSelectTts`, `customButtonDeckOptions`, `customButtonMarkCard`, `customButtonToggleMicToolBar`, `customButtonToggleAutoAdvance`, `customButtonBury`, `customButtonSuspend`, `customButtonDelete`, `customButtonEnableWhiteboard`, `customButtonToggleEraser`, `customButtonToggleStylus`, `customButtonSaveWhiteboard`, `customButtonWhiteboardPenColor`, `customButtonShowHideWhiteboard`, `customButtonClearWhiteboard`, `customButtonUserAction1`, `customButtonUserAction2`, `customButtonUserAction3`, `customButtonUserAction4`, `customButtonUserAction5`, `customButtonUserAction6`, `customButtonUserAction7`, `customButtonUserAction8`, `customButtonUserAction9` — **feature dependency: Unit 6 Reviewer toolbar/actions**. Current toolbar/action registry has no persisted ordering/custom-button consumer. |
| Switch Profile | No keyed preference XML. **Flutter now (existing Unit 2 profile route/runtime)**; profile list and active profile are stored by `SharedProfileRuntime` in app-wide key `anki.shared.runtime.v1`. Profile-scoped collection and reminder data remains owned by its existing profile/runtime services. |
| Controls | `gestures` — **Flutter now**, app-wide bool; Reviewer parser now gates gestures on this master setting (default false). `gestureCornerTouch` — **Flutter now**, app-wide bool feeding the parser's center-vs-nine-point mode. `swipeSensitivity` — **Flutter now**, app-wide integer 20–180, feeding parser sensitivity as a ratio (default 100). `controlsScreen` is a screen key. `showKeyboardShortcuts`, `controlsTabLayout` — **Android host**, the source preference launches/controls an Android keyboard shortcut preference surface and tab layout has no Flutter control-map tabs. Reviewer binding keys `binding_SHOW_ANSWER`, `binding_ANSWER_AGAIN`, `binding_ANSWER_HARD`, `binding_ANSWER_GOOD`, `binding_ANSWER_EASY`, `binding_TOGGLE_FLAG_RED`, `binding_TOGGLE_FLAG_ORANGE`, `binding_TOGGLE_FLAG_GREEN`, `binding_TOGGLE_FLAG_BLUE`, `binding_TOGGLE_FLAG_PINK`, `binding_TOGGLE_FLAG_TURQUOISE`, `binding_TOGGLE_FLAG_PURPLE`, `binding_UNSET_FLAG`, `binding_BURY_CARD`, `binding_SUSPEND_CARD`, `binding_RESCHEDULE_NOTE`, `binding_CARD_INFO`, `binding_PREVIOUS_CARD_INFO`, `binding_BURY_NOTE`, `binding_SUSPEND_NOTE`, `binding_DELETE`, `binding_MARK`, `binding_EDIT`, `binding_TAG`, `binding_ADD_NOTE`, `binding_PAGE_UP`, `binding_PAGE_DOWN`, `binding_BROWSE`, `binding_STATISTICS`, `binding_EXIT`, `binding_PLAY_MEDIA`, `binding_RECORD_VOICE`, `binding_REPLAY_VOICE`, `binding_SAVE_VOICE`, `binding_TOGGLE_WHITEBOARD`, `binding_whiteboard_TOGGLE_ERASER`, `binding_whiteboard_UNDO`, `binding_whiteboard_REDO`, `binding_whiteboard_CLEAR`, `binding_TOGGLE_ERASER`, `binding_CLEAR_WHITEBOARD`, `binding_CHANGE_WHITEBOARD_PEN_COLOR`, `binding_UNDO`, `binding_REDO`, `binding_TOGGLE_AUTO_ADVANCE`, `binding_SHOW_HINT`, `binding_SHOW_ALL_HINTS`, `binding_USER_ACTION_1`, `binding_USER_ACTION_2`, `binding_USER_ACTION_3`, `binding_USER_ACTION_4`, `binding_USER_ACTION_5`, `binding_USER_ACTION_6`, `binding_USER_ACTION_7`, `binding_USER_ACTION_8`, `binding_USER_ACTION_9` — **feature dependency: Unit 7 Reviewer input / Controls binding editor**. Flutter reads the compatible key set to resolve existing Reviewer actions but provides no binding editor or source-compatible edit UI yet. Previewer keys `previewer_BACK`, `previewer_NEXT`, `previewer_MARK`, `previewer_EDIT`, `previewer_REPLAY_AUDIO`, `previewer_TOGGLE_BACKSIDE_ONLY`, `previewer_TOGGLE_FLAG_RED`, `previewer_TOGGLE_FLAG_ORANGE`, `previewer_TOGGLE_FLAG_GREEN`, `previewer_TOGGLE_FLAG_BLUE`, `previewer_TOGGLE_FLAG_PINK`, `previewer_TOGGLE_FLAG_TURQUOISE`, `previewer_TOGGLE_FLAG_PURPLE`, `previewer_UNSET_FLAG` — **feature dependency: Unit 9 Card Browser Previewer bindings**; current Previewer actions have no binding editor. `userActionsControls` is a source category heading for the nine user-action binding rows. |
| Accessibility | `doubleTapTimeout` — **Flutter now**, app-wide integer 0–1000 ms, consumed by the Reviewer gesture parser (default 200 ms). `accessibilityScreen` is a screen key. `cardZoom`, `imageZoom`, `answerButtonSize`, legacy `answerBtnSize`, `showLargeAnswerButtons`, `showCardAnswerButtonTime`, `safeDisplay` — **feature dependency: Unit 6 Reviewer rendering/accessibility**; current card renderer has no matching zoom/sizing/timing/safe-area consumers. `relativeCardBrowserFontSize` — **Flutter now**, app-wide integer 10–200 with default 100; restored into a scoped `MediaQuery.textScaler` on Card Browser. The legacy/current answer-button-size aliases are documented and not rewritten. |
| Backups | `backupsScreen`, `backups_help`, `minutes_between_automatic_backups`, `daily_backups_to_keep`, `weekly_backups_to_keep`, `monthly_backups_to_keep` — **feature dependency: Unit 13 backup route/service**. The Flutter app currently has no backup scheduler/retention service; there is no settings-only UI. |
| Advanced | `pref_screen_advanced` is a screen key. `deckPath` — **Android host** storage/directory provider. `resetLanguages` — **feature dependency: Unit 13 language/backend reset action**; the Flutter preference only selects the UI locale and has no Core language-reset contract. `double_scrolling`, `category_workarounds`, `softwareRender`, `useFixedPort`, `allow_dangerous_js_api` — **Android host** device/workaround, rendering, socket, and WebView security configuration. `useInputTag`, `disableExtendedTextUi`, `noteEditorNewlineReplace`, `autoFocusTypeInAnswer` — **feature dependency: Unit 10 Note Editor**. `mediaImportAllowAllFiles` — **feature dependency: Unit 13 Import/export host picker**. `allowTemplateAudioRecording` — **feature dependency: Unit 11 Card Template Editor**; template media recording is not implemented by the current editor. `category_plugins`, `providerEnabled`, `thirdpartyapps_link`, `tts`, `allowCardExternalLaunch` — **Android host** plugin/provider, package/intent, system TTS/settings, and external launch integrations; Flutter exposes no matching native host surface. |
| About | No keyed preference XML. The current Flutter app has no About destination; **feature dependency: Unit 17 app information/host links** only if that unit's source map assigns the About surface. No global setting or dead menu entry is added. |

## Implemented controls, scope and migration

The shared Preferences route is reachable from Deck Picker's accessible settings
button and preserves route-stack restoration/back navigation. The currently
implemented source-owned controls use AnkiDroid-compatible app-wide keys and
`SharedPreferencesAsync`: `appTheme`, `language`, `showAudioPlayButtons`,
`showAnswerButtons`, `hideHardAndEasy`, `gestures`, `gestureCornerTouch`,
`swipeSensitivity`, `doubleTapTimeout`, `centerVertically`,
`answerButtonPosition`, `showTopbar`, `relativeCardBrowserFontSize`, and
`card_browser_show_media_filenames`.
`ReviewerInputPreferences` validates types/ranges and safely falls back to
source-compatible defaults without writing over old values. Each write is read
back before the visible state is updated; failed writes reload the stored value
so an unsaved slider position is not presented as persisted state. `AppRouter` restores theme/locale at
startup; profile switching does not scope or reset these app preferences. The Flutter settings retain exact source keys and values in the Flutter app-wide
preferences store, so existing Flutter-owned values remain untouched. AnkiDroid
Android `SharedPreferences` live inside a different application package and are
not readable by this Flutter app; the current project has no exported-preferences
import adapter. Therefore values installed in the separate AnkiDroid app do not
auto-migrate and this remains a migration gap if importing Android preference
files is part of the product requirement. Unknown language tags are preserved
until user selection, and legacy `answerBtnSize` is not rewritten. New strings are English fallback ARB
entries; generated locale accessors use the repository's current English
fallback convention for untranslated locales.

The focused tests assert the actual `MaterialApp` theme/locale restoration,
preference-key persistence, Reviewer gesture parser configuration/master gate,
audio replay control visibility, and Preferences route navigation. The
downstream dependencies above are the remaining parity gaps and should be
dispatched to the named units; they are intentionally not represented as inert
switches in this route.
