# V9 validation and remaining differences

The comparison uses AnkiDroid 2.25.3 and the integrated Flutter application at
`891aefde`. See [Unit 93](UNIT93.md) for regeneration. Of 3,242 locators,
1,808 still have review_status=unverified. Source files, test classes and
repeated UI entries overlap. These counts cannot measure feature completion.
The historical classification and platforms fields remain frozen. Use the
review columns and the host evidence below to interpret them.

## Builds and journeys

[CI run 49782930633](https://github.com/JohnXu22786/anki-dart/actions/runs/49782930633)
was queued when checked at that commit. The following observations describe
that snapshot. A build alone cannot check interaction on a device.

| Host | GitHub job at observation | Local evidence |
| --- | --- | --- |
| Android | Flutter Android build queued | No APK or device journey. Widget, shortcut and notification dispatch still need a launcher. |
| iOS | Flutter iOS build queued | No simulator or device run. No signing or background delivery evidence. |
| Linux | Flutter Linux desktop build queued | Missing GTK 3 development package. Linux x64 hosted Flutter tests only. |
| macOS | Flutter macOS desktop build queued | No app launch, native file picker or notification test. |
| Windows | Flutter Windows desktop build queued | No app launch, path or native library check. |
| Web | Flutter web build queued | Local release build passed. Browser checks below. |

For native follow-up, build the corresponding target in .github/workflows/ci.yml.
Open a fresh collection, create a Journey deck and one basic note, search,
select all, edit the answer, rate Good once, close and reopen. Verify the
edited answer, one review record and deck totals. Repeat with a local backup
and restore, checking media. Test host callbacks separately where available.
The loopback self-hosted sync checks in Unit 87 do not imply permission for a
third-party client to use AnkiWeb. No official account was used.

## Reproduce the local checks

Run the Unit 56, 64, 72 and 93 Python checks and their unittest suites from
the repository root. All 11 tests passed. Unit 75 preference regeneration
matched the committed inventory. On Linux with the native Core bridge and
Flutter dependencies available, run from apps/anki:

```sh
flutter analyze --no-pub
flutter test --no-pub -r expanded test/{reviewer_card_audio,card_template_editor_core_mapping,audio_button_preferences,backup_policy,deck_picker_core_repository,deck_picker_screen,deck_shortcut_host,import_file,note_editor_screen,occlusion_editor,review_reminder_tap_routing,core_collection_flows,local_report,reviewer_screen,card_browser_preview_screen,shared_preferences_screen,collection_card_browser_preview,card_browser_screen,core_backend_integration,media_check_screen,card_template_editor_screen,deck_picker_reviewer_route}_test.dart
flutter build web --no-pub --no-web-resources-cdn --no-wasm-dry-run
(cd ../../packages/anki_collection_sqlite && dart compile js tool/web_persistence_smoke.dart -o ../../apps/anki/build/web/web_persistence_smoke.js)
python3 -m http.server 8295 --bind 127.0.0.1 --directory build/web
```

With Playwright and its engines installed, in another shell in apps/anki:

```sh
set -e
export ANKI_WEB_BASE_URL=http://127.0.0.1:8295
for engine in chromium firefox webkit; do
  export ANKI_WEB_BROWSER="$engine"
  node tool/web_lifecycle_smoke.cjs
  node tool/web_persistence_browser_smoke.cjs
done
```

The 22 Flutter suites passed 654 tests on the integrated commit. Its analyzer
reported 22 style findings. The Unit 94 patch adds control-flow braces and
simplifies one test interpolation. Flutter analysis then reported no issues.
The Web build used the integrated commit before these style edits, with
the Unit 94 smoke script run against the resulting assets. The initial
answer-only selector timed out in all three engines. The Flutter semantics
tree now exposes the question and revised answer together, so the updated
assertion checks the full text after flipping.

The same 654 Flutter tests passed after the style fixes. WebKit also exposed
a race when the test searched a deck that already displayed its only note.
The redundant search could complete after selection and clear it. The final
script selects directly from the deck, then tests filtering and Enter with
two distinct rows after CSV import. It does not assert that a selection
survives a new query.

| Playwright engine | Lifecycle | Persistence |
| --- | --- | --- |
| Chromium | Passed | Passed |
| Firefox | Passed | Passed |
| WebKit | Passed | Passed |

All six final runs passed on loopback. The lifecycle flow checked selection,
editing, export, one persisted Good rating after reload, profile changes and
recovery. Persistence also checked APKG import, text export, media and
rollback. These Linux browser runs used software rendering with Playwright
host dependency validation skipped. They do not cover physical mobile
browsers, OS notifications or remote sync.
