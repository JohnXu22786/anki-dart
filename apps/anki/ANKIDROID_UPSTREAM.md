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
macOS, Linux, Windows, and Web implementations. Video playback is implemented
in `lib/reviewer_video.dart`, with AV group coordination in
`lib/reviewer_card_audio.dart` and `lib/reviewer_session_controller.dart`.
`ReviewerVideoHtmlExtension` keeps the video in its card HTML position and
maps its dimensions, object-fit, poster, controls, muted, loop, and authored
autoplay attribute into the platform player; percentage dimensions resolve
against bounded Flutter layout constraints, while percentages in an unbounded
axis fall back to intrinsic sizing. The Flutter surface always renders
inline on all targets; the Web player sets `playsInline` unconditionally, and
native playback does not emulate iOS WebView fullscreen behavior. Linux desktop
uses the system libmpv and epoxy libraries; builds require `libmpv-dev` and
`libepoxy-dev`, and runtime requires a compatible libmpv installation. Every
`<source>`
alternative is attempted in order; a failed initialization is disposed before
trying the next candidate. Poster URLs use the same HTTP(S) base resolution as
video URLs; an unavailable poster is omitted without preventing playback.
Local collection files use the existing media resolver; absolute remote URLs
remain URLs. Root-relative and protocol-relative remote sources resolve
against the current HTTP(S) Web origin (`Uri.base`); native targets without
such an origin return the nonblocking unavailable state. Raw authored
`<video>` elements are additionally assigned card-scoped play IDs and joined
to the side's ordered media group; the pinned AnkiDroid `AvTagList` only
contains recognized sound references, while `SoundUtils.expandSounds()` adds
`data-play` completion hooks to its generated video tags. Raw videos autoplay
only when authored with `autoplay` and enabled by the effective deck setting;
explicit Replay plays them regardless of the HTML autoplay attribute. The
MediaKit adapter uses libmpv on native targets and an HTML `<video>` element
on Web. The browser therefore retains its own supported-codec and autoplay
policies. For `.mp4`, `.mpg`, `.mpeg`, and `.webm` sound tags, MediaKit video-
track metadata distinguishes video from audio-only containers; the latter
continue through the audio player. AV items retain source order and unique
card-scoped play IDs. Ended videos resume the AV group, early pause or an explicit audio-only Stop
completes it as stopped, and registry playback waits for rendered widget/player
readiness so initial autoplay cannot race HTML creation. Teardown cancels
pending playback and disposes player resources. Focused tests cover HTML
parsing/rendering, local and remote sources, player lifecycle/error, audio
coexistence, group completion/cancellation, ambiguous containers, and replay
indices.

The implementation is original AGPL-3.0-or-later code; no upstream code was
copied. Source mapping and hashes for `VideoPlayer.kt`, `SoundUtils.kt`,
`CardMediaPlayer.kt`, their adjacent tests, and the Reviewer host are recorded
in `ANKIDROID_SOURCE.sha256`. `video_player` is BSD-3-Clause; `media_kit`,
`media_kit_video`, `video_player_media_kit`, and the `media_kit_libs_*_video`
packages are MIT-licensed at the locked versions listed in `pubspec.lock`.
The platform library package licenses are included with their package
archives; the archive SHA-256 values are recorded by `pubspec.lock`. Root
`COPYING` remains unchanged.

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

## Flutter Deck Options Auto Advance editing

Unit230 adds the five Auto Advance values consumed by the collection-backed
Reviewer to the existing normal-deck Deck Options editor: question action,
answer action, question seconds, answer seconds, and wait-for-audio. The
existing daily new/review limits remain in that editor. The update targets the
selected normal deck's existing DeckConfig preset; it keeps unrelated fields
and absent Core-default fields, and stores the combined edit as one undoable
collection operation. Filtered decks keep their separate unsupported action.

The behavior audit used AnkiDroid 2.25.3 at commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. `AutoAdvanceSettings.kt` loads the
five values through the deck's current config. `QuestionAction.kt` supports
Show Answer (0) and Show Reminder (1), defaulting unknown codes to Show Answer.
`AnswerAction.kt` supports Bury Card (0), Again (1), Good (2), Hard (3), and
Show Reminder (4), defaulting unknown codes to Bury Card. `DeckConfig.kt`
defines absent wait-for-audio as true and both timer durations as 0 seconds;
`AutoAdvance.kt` confirms that non-positive durations do not schedule an
action. The pinned sources define no editor-specific upper limit or validation
for these durations, so Flutter accepts finite non-negative decimal seconds.
AnkiDroid's `DeckOptions.kt` is a WebView route to Core's Deck Options page;
the Auto Advance settings model itself is the native source boundary used for
the Reviewer. The source hashes are recorded in `ANKIDROID_SOURCE.sha256`.

The Flutter implementation remains original AGPL-3.0-or-later code; no
upstream implementation was copied.


## Deck Picker source localization coverage

The Flutter Deck Picker uses AnkiDroid 2.25.3 locale resources for six exact
message mappings: `search_decks` → `searchDecks`, `menu_add` → `deckPickerAdd`,
`new_dynamic_deck` → `createFilteredDeck`, `create_subdeck` → `createSubdeck`,
`dialog_cancel` → `deckPickerCancel`, and `dialog_ok` → `deckPickerOk`. The
`menu_add` translation uses the Deck Picker-specific `deckPickerAdd` key so
other screens keep their existing app-wide Add copy. These resources are in
`AnkiDroid/src/main/res/values*/01-core.xml`, `02-strings.xml`, and
`03-dialogs.xml` at commit `d9bf072f814a0c37d30a694192593b31ff2df875`.
The Flutter locale IDs retain source language and region distinctions where
provided (including Spanish, Portuguese, and Chinese variants); Android locale IDs are mapped to Flutter IDs (`ind` → `id`; Hebrew `heb`/`iw`
→ `he`). Filipino (`fil`) and Tagalog (`tgl`) source catalogs remain separate
Flutter locales (`values-tgl` uses the BCP 47 `tl` code).
Missing source translations are omitted from the locale ARBs and resolve through
Flutter's English fallback. Framework widgets use English labels if Flutter has no
framework locale for the selected source locale. This is Deck Picker string
coverage only, not a full app translation catalog. Exact source resource hashes are recorded in
`apps/anki/ANKIDROID_SOURCE.sha256`. AnkiDroid translations are
GPL-3.0-or-later; this app's localization resources retain the app's existing
license. Root `COPYING` is unchanged.

## Note Editor source localization coverage

The Note Editor's own titles, tag controls, deck search, Save/Cancel/Add/Confirm
actions, and saving/saved status use source-matched AnkiDroid 2.25.3 resource
strings. Mappings and per-locale extracted values are checked in at
`test/data/note_editor_localization_manifest.json`; each copied Android value
records its exact `values-*` resource path and that file's SHA-256. The pinned
AnkiDroid source commit is `d9bf072f814a0c37d30a694192593b31ff2df875`; mapped
resource files are `01-core.xml`, `02-strings.xml`, `03-dialogs.xml`, and
`07-cardbrowser.xml`.

Locale qualifiers preserve source distinctions: `id` uses `values-ind`, `he`
uses `values-iw`, Filipino `fil` uses `values-fil` while Tagalog `tl` uses
`values-tgl`, and Spanish, Portuguese, and Chinese region variants use their
matching Android qualifiers. The generic Chinese locale only uses generic
source resources. The Note Editor validation call site also uses Anki Core's
`ftl/core/adding.ftl` and `ftl/core/notetypes.ftl` messages, pinned to
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The manifest records those source
IDs and SHA-256 hashes. That pinned checkout contains only English FTL
resources, so those validation messages use English for all locales. The
missing-cloze validation drops the source question "Proceed?" because the
current editor maps that result to a blocking failure and has no confirmation
action. Where an Android locale resource inherits English or
the Note Editor copy has no corresponding pinned source resource, the app keeps
its English fallback. The manifest enumerates every Note Editor string and
documents those gaps; it does not use another language's translation as a
substitute. AnkiDroid translations are GPL-3.0-or-later and Anki Core source is
AGPL-3.0-or-later; this app's ARBs retain their existing license. No upstream
implementation code was copied.


## Reviewer voice localization

Reviewer voice controls and permission-denied feedback use exact AnkiDroid 2.25.3
translations where the source value is translated: `start_recording` maps to
`reviewerRecordVoice`, `stop_recording` to `reviewerStopVoiceRecording`,
`play_recording` to `reviewerReplayVoice`, and
`microphone_permission_denied_message` to `reviewerVoicePermissionDenied`.
Sources are `AnkiDroid/src/main/res/values*/02-strings.xml` and
`03-dialogs.xml` at commit `d9bf072f814a0c37d30a694192593b31ff2df875`. Locale
qualifiers preserve region variants (`es-rAR` → `es_AR`, `es-rES` → `es_ES`,
`pt-rBR` → `pt_BR`, `pt-rPT` → `pt_PT`, `zh-rCN` → `zh_CN`, and `zh-rTW` →
`zh_TW`); `ind` → `id`, `iw`/`heb` → `he`, and `tgl` → `tl` while Filipino
(`fil`) remains separate. Source values that remain English and voice messages
without source equivalents retain the app's English fallback. State-specific
tooltips, save/saved/failed/unavailable feedback have no matching source
resources, so they are intentionally left in English.

iOS and macOS `InfoPlist.strings` purpose text is provided for the 39
supported source locales whose `microphone_permission_explanation` differs
from the English default. Each localized purpose is adapted to describe
temporary voice-answer recording during review, omitting the separate
card-audio feature in the pinned source. Locale qualifiers are mapped to Apple
bundle IDs, including region variants (`es-AR`, `es-ES`, `pt-BR`) and Apple's
Chinese script IDs (`zh-Hans`, `zh-Hant`), plus aliases (`ind` → `id`,
`heb`/`iw` → `he`). Other locales use the
English `NSMicrophoneUsageDescription` fallback because the pinned source
provides no translated explanation. All source resource hashes appear in
`ANKIDROID_SOURCE.sha256`. No voice is stored in note fields. Exact
source resource hashes appear in `ANKIDROID_SOURCE.sha256`. AnkiDroid source
translations are GPL-3.0-or-later; the app's adapted localization remains
covered by its existing license. No upstream implementation code was copied.
