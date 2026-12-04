# Forgotten Cards behavior provenance

The Deck Picker's **Review forgotten cards** option follows AnkiDroid 2.25.3
at commit `d9bf072f814a0c37d30a694192593b31ff2df875` and Anki Core at the
matching pinned source in `/workspace/anki-core-official`.

AnkiDroid `CustomStudyDialog.kt` supplies the forgotten-days value to the
`forgotDays` request field, defaults it to 1, and persists the last value in
`forgottenDays`. Its text is parsed as a positive signed 32-bit integer, so
the accepted range is 1 through 2,147,483,647. `DeckPicker.kt` provides the
exact search used to check whether matching cards exist before enabling
Create. The chosen deck search follows Core's normal `deck:` semantics,
including its subdecks.

Anki Core `rslib/src/scheduler/filtered/custom_study.rs` defines the actual
session: `rated:<days>:1` AND the selected deck, random order, limit 99,999,
and `reschedule: false`; it reuses the filtered deck named “Custom Study
Session”, rejects a normal deck with that name, and rejects empty matches.
The availability query excludes suspended, buried, and filtered-deck cards,
matching the cards that filtered-deck construction can move. Search terms are
written with the shared structured search writer, preserving deck-name
escaping.

The app code is original AGPL-3.0-or-later code. The behavior above was
independently implemented from the following source files; no upstream code
was copied:

| Source | SHA-256 |
| --- | --- |
| AnkiDroid `AnkiDroid/src/main/java/com/ichi2/anki/DeckPicker.kt` | `9859b3f9a604b52a67193027fcdec2b2e67e6a50a1ea04f760425822a23ac242` |
| AnkiDroid `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/customstudy/CustomStudyDialog.kt` | `f05c630547dd440016e6a7b613e3bc7200d99b52fd5cb526983cc3fcc3a2459d` |
| AnkiDroid `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/customstudy/CustomStudyViewModel.kt` | `331d8bab14d22e5f1365bd6c8cff237cf0cd8c5cbc8cd2f37793c6891ce25822` |
| AnkiDroid `AnkiDroid/src/test/java/com/ichi2/anki/dialogs/CustomStudyDialogTest.kt` | `2a236b521058e09e2c96ac147db70995629de2c6c4d4f079ff01a0a413e26306` |
| Anki Core `rslib/src/scheduler/filtered/custom_study.rs` | `8701f9bbd428ab3651e6343af9a6567a4ed28c094269b4b2dab20b5810e1732a` |
| Anki Core `proto/anki/scheduler.proto` | `9ebdd150185cdaccef2a7957481361b869344e573cce4dc0be77489cac7b71e3` |

AnkiDroid's source is GPL-3.0-or-later and Anki Core's source is AGPL-3.0-or-later.

## Reviewer answer timer display

The collection-backed Reviewer displays elapsed answer time from the selected
card's effective home-deck configuration. Timer state uses the existing shared
`CardReviewTimer` model for monotonic start, stop, and resume accounting; the
Flutter host owns display ticks and app lifecycle notifications. The stored
`millisecondsTaken` path remains the pre-existing uncapped elapsed value passed
to collection answering, which applies `capAnswerTimeToSecs` when recording.

The behavior audit follows AnkiDroid 2.25.3 at commit
`d9bf072f814a0c37d30a694192593b31ff2df875`: `AnswerTimer.kt:11–27` configures
hidden or running display state per card, `AnswerTimer.kt:30–88` stops,
pauses, and resumes, and `AnswerTimerState.kt:5–21` defines those states.
`ReviewerViewModel.kt:231–236` consults `stopTimerOnAnswer` only for a visible
timer; `ReviewerViewModel.kt:689–693` resolves visibility and the time limit
for each new card. `ReviewerFragment.kt:526–530` attaches the timer to the
Android lifecycle and binds state to its view. `Card.kt:266–309` resolves the
time limit and timer visibility through `currentDeckId()`, which selects
`oDid` for filtered cards.

The implementation is an independent Dart adaptation; no upstream code was
copied. AnkiDroid is GPL-3.0-or-later; the new Flutter UI and controller remain
AGPL-3.0-or-later. The existing shared `CardReviewTimer` model already carries
the LibAnki Card timer attribution. Pinned source hashes for these files are
recorded in `ANKIDROID_SOURCE.sha256`.

## Reviewer card audio playback

The collection-backed Reviewer resolves local sound references from the
rendered question and answer HTML through the active collection's media store.
It preserves unresolved references and remote URLs, renders tap-to-play controls
for resolved local media, and plays card audio in source order through
`audioplayers` byte sources. Autoplay follows the effective home-deck
`disableAutoplay` setting. Showing the answer autoplays its answer-side media;
explicit Replay on the answer side replays question audio first when
`skipQuestionWhenReplayingAnswer` is false, followed by answer-side media.
Explicit Replay on the question side uses that side's source order. Missing
media and player failures do not abort review; playback completion is exposed
on the session controller and gates Auto Advance scheduling/actions.

The collection-backed Reviewer now owns one shared `AutoAdvance<Int64>` adapter
per session. It resolves each displayed card's effective home-deck `DeckConfig`
(including Core defaults), schedules on question/answer transitions, exposes an
accessible opt-in control that starts disabled, and dispatches the modeled
show-answer, Again/Hard/Good, bury-card, and localized reminder actions. Audio
completion gates side scheduling and in-flight actions; job cancellation covers
side/card changes, disable, timebox, non-resumed route lifecycle, and disposal.
The bury route uses the collection's undoable card operation and then reloads
the scheduler-selected queue.

The audit follows AnkiDroid 2.25.3 at pinned commit
`d9bf072f814a0c37d30a694192593b31ff2df875`: `ReviewerViewModel.kt:210–237`
and `:563–566` load answer-side audio, `:582–610` updates the card and plays
question-side audio, and `:695–698` selects the visible side for explicit
replay. `AutoAdvance.kt` owns the two cancellable side jobs and deck setting
refresh; `ReviewerViewModel.kt:119,137,151–159,210–229,414–437,472–478,595–606,796–805`
owns timer initialization, audio callback scheduling, toggle feedback/order,
side transitions, card refresh, and action routing. `ReviewerFragment.kt:142–147`
and `:594–610` cancel scheduled work on stop and before the timebox dialog.
`CardMediaPlayer.kt:122–164, 236–258, 312–315` owns AV tag order,
autoplay, completion callbacks, and question replay preference; `CardSoundConfig.kt`
resolves those settings for the card's effective deck. `SoundUtils.kt:50–104`
expands audio references to replay links. Source hashes are recorded in
`ANKIDROID_SOURCE.sha256` records exact hashes for `AutoAdvance.kt`,
`ReviewerViewModel.kt`, `ReviewerFragment.kt`, and `CardSoundConfig.kt`.

The Flutter implementation and tests are original AGPL-3.0-or-later code; no
upstream code was copied. The `audioplayers` plugin registers Android, iOS,
macOS, Linux, Windows, and Web implementations. Video playback remains follow-up
work. The playback completion future now gates Reviewer Auto Advance.

## Reviewer keyboard and gesture integration

The Flutter Reviewer reads the source `binding_<ViewerCommand>` preferences,
resolves absent values through the existing AnkiDroid default table, and builds
the ordered `ReviewerBindingMap`. Flutter key events are projected into the
existing key candidate dispatcher; the host maps supported logical keys to
the corresponding Android key-code numbers and supplies Flutter's generated
character as the Unicode candidate. The current `ReviewerViewAction` route
selects the collection-backed show-answer, answer-rating, bury-card, media
replay, and Auto Advance operations. `REPLAY_VOICE` remains unhandled because
this Reviewer host has no voice replay flow; `PLAY_MEDIA` uses visible-side
card media playback. Other unsupported host actions also remain unhandled.
Binding side checks and input-focus suppression run before dispatch.

Card HTML receives raw Flutter pointer events through its own hit-test region,
then the existing `GestureParser` applies source tap-grid, double-tap timeout,
swipe-sensitivity, and scroll suppression behavior. Gesture registrations use
`ReviewerBindingMap` order and stop at the first action accepted by the source
side guard. Taps on Reviewer controls are outside the card HTML hit region.
The route reads `gestureCornerTouch`, `swipeSensitivity`, and `doubleTapTimeout`
with AnkiDroid defaults. As in the pinned `ReviewerFragment`, gesture routing
uses binding registrations directly; the separate `GestureProcessor.isEnabled`
flag is not a gate on Reviewer `BindingMap.onGesture()`.

Flutter does not expose Android `KeyEvent.getUnicodeChar(metaState)`,
`MotionEvent` axes, WebView scroll state, or AnkiDroid's WebView JavaScript
gesture bridge. The key adapter uses Flutter logical-key labels and generated
characters, cannot guarantee Android keyboard-layout equivalence, and does not
dispatch Android axis or multi-finger events. This is an independent
AGPL-3.0-or-later adaptation; no upstream implementation was copied. Exact
source and adjacent test hashes are in `ANKIDROID_SOURCE.sha256`.
