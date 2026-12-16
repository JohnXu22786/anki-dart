# Unit 120: six-target validation

This record summarizes build and runtime evidence for candidate
`6ab8c7975411462f530c154085f13a0e16cca939` (short SHA `6ab8c797`). Evidence
was collected for that candidate; later documentation and audit commits do not
change the code under validation. This is an environment-limited validation,
not a claim that all five native targets were installed and exercised.

## Native targets

| Target | Build result | Install / launch / runtime evidence |
| --- | --- | --- |
| Linux | Flutter debug bundle built successfully (`build-linux`). The build used locally extracted Debian 13 libraries and headers for GTK/WebKitGTK, GStreamer, libsecret, mpv, GLES and dependencies, with pkg-config/linker paths; no host packages were installed. | The debug bundle launched under Xvfb and a D-Bus session. First-run onboarding was observed in the supplied screenshot; the harness stopped the process after 35 seconds (recorded as exit 124). This is a short smoke, not a full workflow or physical-device test. An ATK bridge warning appeared. |
| Android | APK build was not available: Flutter reported no Android SDK (`build-apk`). | Install and launch not run. |
| iOS | Build not available: this Flutter SDK reports no `ios` build subcommand (`build-ios`). | Install, simulator and device launch not run. |
| macOS | Build not available: this Flutter SDK reports no `macos` build subcommand (`build-macos`). | Install and launch not run. |
| Windows | Build not available on this Linux host (`build-windows`: Windows builds require a Windows host). | Install and launch not run. |

The separate Linux `integration_test/platform_acceptance_journey_test.dart`
run passed on candidate `6ab8c797`; it is automated platform journey evidence,
not evidence for the four unavailable native builds or physical hardware.

## Browser targets

The candidate Web build completed (`build-web`). Chromium, WebKit and Firefox
each passed the lifecycle and persistence browser smoke scripts
(`play-chromium`, `play-webkit`, `play-firefox`). The lifecycle checks report
first-run collection creation, origin-scoped storage, profile switching,
reload/reopen persistence, recovery after a failed operation, and visible
failure for a missing selected generation. Persistence checks report SQLite,
CSV import/rollback, profile isolation, media persistence/export, APKG import,
text export, review persistence and search; all reported `pageErrors: []`.
These are browser automation runs using the local test server, not physical
mobile browser or OS notification tests.

The Web build also reported untranslated ARB messages (including 412 for
`zh_CN` and 643 for `ar`). Flutter completed the build, but fallback text and
localization coverage remain a product limitation; this unit did not perform a
translation pass.

## Scope and retained limits

This unit records validation; it does not change application implementation.
The platform adapter and capability boundaries remain documented in the
[feature capability matrix](../apps/anki/docs/feature-capabilities.md). In
particular, Android inbound VIEW/SEND intents remain unsupported, Web sync
continues to require the configured self-hosted server bridge, abandoned crop
cleanup is not guaranteed for Core, and no implicit AnkiWeb authorization is
claimed. Browser automation does not establish physical-device, background
notification, or accessibility coverage.

Evidence artifacts are retained with the task validation record and are not
linked by machine-local paths here. Build success, installation, process
launch, automated smoke, and physical-device verification are separate
claims; only the evidence listed above is marked complete.
