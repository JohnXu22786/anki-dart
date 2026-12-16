# Unit 91: display, localization, and accessibility inventory

This inventory records the shared Flutter implementation and the remaining
platform-dependent gaps found while auditing unit 91. Cross-platform UI and
preference behavior belongs in `apps/anki`; OS-specific behavior should remain
behind Flutter plugins or conditional platform adapters.

## Existing shared behavior

- **Theme and language:** `apps/anki/lib/app_router.dart` loads the persisted
  theme and locale, applies `ThemeMode` and locale to the root `MaterialApp`,
  and wires the global preferences screen to update them. Localization is
  generated from `apps/anki/lib/l10n`.
- **Display sizing:** `reviewer_display_preferences.dart` validates card,
  image, and answer-button zoom values and imports legacy AnkiDroid values.
  The reviewer applies card scaling and exposes settings in
  `global_preferences_screen.dart`.
- **Browser layout and keyboard:** `card_browser_screen.dart` uses a shared
  responsive toolbar, scrollable action groups, focus nodes, and keyboard
  shortcuts. Browser rows expose semantic labels and tooltips.
- **Review layout and input:** `reviewer_screen.dart` adapts its controls to
  available space, keeps keyboard focus, and gives rating actions semantic
  labels. `reviewer_whiteboard.dart` uses one responsive toolbar that changes
  orientation when its available width allows it.
- **Existing verification:** `card_browser_screen_test.dart` covers 320px
  layouts, 2x text, and landscape; `reviewer_screen_test.dart` covers Arabic
  RTL, dark theme, 2x text, rotation, rating semantics, and whiteboard actions.

## Platform-dependent / incomplete

- The `keepScreenOn` preference is persisted by the global preferences screen;
  `ReviewWakeLock` serializes the platform toggle requests. Actual wake-lock
  behavior depends on the platform plugin and can fail on unsupported targets.
- The inspected app exposes no shared full-screen preference or root-level
  full-screen controller. Full-screen/window-chrome control is platform and
  host-window specific; web browser chrome cannot be made identical to native
  app chrome.
- Most app UI consumes the operating system's text scaler, and there is no
  global app-wide text-size preference. Reviewer card zoom is separate from
  interface text size. Browser rows currently apply the browser's own font
  scale, so their behavior under system text scaling needs dedicated validation.
- Reduced-motion behavior is not explicitly overridden by these screens;
  Flutter/platform accessibility settings remain the source of system motion
  preference. Add custom motion only with a shared `MediaQuery`-aware policy.
- Screen-reader behavior can be exercised with Flutter semantics tests, but
  actual VoiceOver/TalkBack/browser assistive-technology behavior requires
  device-level validation. Web fullscreen behavior remains constrained by
  browser and host-window capabilities.

## Suggested next verification

Keep layout and accessible names in shared Flutter widgets. Add targeted cases
only where a regression is observed: Chinese long labels, Arabic RTL at 320px,
large system text in browser and whiteboard controls, keyboard traversal and
Escape behavior, and semantics for every icon-only action. Validate wake-lock,
window fullscreen, and screen-reader behavior on each supported host, since
widget tests cannot establish those native/browser capabilities.

The V9 browser widget test combines Chinese and Arabic at 320 logical pixels and 2x text scaling. It checks a localized tooltip, directionality, the accessible tap action, and Tab then Escape while the menu is open.
