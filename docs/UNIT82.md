# Template, rendering, and media parity

## Shared behavior already present

The Flutter template editor in `apps/anki/lib/card_template_editor_screen.dart` edits the collection's ordered templates through `CardTemplateEditorPort`; template identity retains its source ordinal through reordering. Its preview is a host preview document (`previewer_javascript.dart`) and uses unsaved edits. Card Browser rendering uses the platform-neutral `BrowserCardTemplateRenderer` in `packages/anki_backend_models`, so this behavior can run on every target that includes the shared Dart package.

The browser renderer selects the card's template ordinal (and the first template for cloze), honors browser-specific question/answer formats with standard-format fallback, exposes `Deck`, `Subdeck`, `Card`, `CardID`, `CardFlag`, and card ordinal fields, handles nested conditional sections and filters, and masks cloze answers in visible question text. The generated cloze HTML also carries the answer in a `data-cloze` attribute, so the question HTML is not suitable for untrusted display or an assertion that answer bytes are absent. It preserves `FrontSide` behavior when requested, and reports malformed/missing template inputs as unavailable. By default, an unknown filter leaves its field text unchanged, matching the browser partial-rendering path; callers may opt into strict rejection of custom filters. The existing fixture coverage is in `packages/anki_backend_models/test/browser_template_rendering_test.dart`.

Reviewer audio is assembled in `apps/anki/lib/reviewer_card_audio.dart`: local sound references become ordered playback links; TTS markup is parsed into speech clips; scripts and styles are excluded from speech fallback text. TTS playback is routed through shared reviewer code with host adapters. The template editor uses a browser-backed preview when needed: JavaScript is enabled to support card scripts. Native preview blocks external navigation through its navigation delegate; Web places the document in a sandboxed iframe without top-level navigation permission, though page scripts can still navigate within that frame. The template editor supplies a no-op command handler, so card commands do not trigger app actions. Treat preview as executing user-authored template code; the bridge is not a script sandbox.

## Verified limits and follow-up plan

| Area | Shared behavior / current boundary | Remaining work |
|---|---|---|
| Template order and naming | Editor can rename, add, remove and reorder templates while preserving source ordinals until save; browser picks by stored template index. | Core integration reorders and reloads two templates and compares the retained card against the editor preview. |
| Deck override and browser formats | Browser renderer takes a deck name and selects `qFormatBrowser` / `aFormatBrowser` with standard fallback. Browser controller supplies the card's original deck when it is available. The editor exposes template name, question, answer and styling; it also edits per-template deck overrides and browser formats. | Validate original-deck vs current-deck semantics against a pinned Core fixture for filtered and moved cards; controller currently falls back to `(Deck)` when the deck lookup is absent. The target applies to newly generated cards. |
| Conditionals, nested cloze and math | Shared renderer covers nested conditionals, cloze ordinals and answer/question rendering. | Browser-row renderer is deliberately partial; it does not run the full Core rendering pipeline. MathJax/cloze and image-occlusion combinations can return unavailable. The native fixture checks a nested cloze with inline math on both paths. This checks markup, not typesetting. |
| Scripts and styles | Template preview injects edited CSS and renders in a WebView with JavaScript enabled. Native preview blocks external navigation; Web limits iframe privileges but does not block frame-local navigation. The editor command callback is a no-op. Reviewer audio removes script/style nodes from fallback speech text. | The preview executes template scripts, so it must only be used for trusted collection content. Navigation restrictions do not sandbox page scripts. Each script view requires an explicit opt-in before creating a WebView. A changed document or token resets consent. |
| Recording, TTS, replay | Reviewer audio links local media and supports TTS through platform playback adapters. | Microphone recording and TTS voice-service availability are host capabilities; not every platform exposes them. The TTS adapter tests cover unsupported Linux speech and missing espeak-ng. Physical microphone coverage remains unverified. No server-independent way can make a missing microphone or OS voice service uniform. |
| Web | Shared template parsing and browser projection can run in Flutter Web; media/TTS and Core-backed rendering depend on host/server capabilities. | Web has no local Core equivalent. Preserve explicit unavailable feedback for Core-only/media operations and rely on server-provided rendered output when available; do not silently claim full parity. |

## Evidence and validation

- Paired renderer sample: with `{{cloze:Text}}` on the question and `{{FrontSide}}<hr id=answer>{{Text}}` on the answer, and `Text = before {{c1::secret}} after`, the visible question masks `secret` as `[...]`; the returned HTML still contains it in `data-cloze="secret"`, while the answer reveals it. This is Core-compatible cloze markup, but it is not an answer-confidential representation.
- Shared renderer behavior: `packages/anki_backend_models/test/browser_template_rendering_test.dart`.
- The native Core integration fixture renders the same saved cloze through renderExistingCard and the editor preview. It checks that visible question text masks the answer and both answers reveal it. The same test saves template overrides twice without reopening. SQLite persistence is checked after closing and reopening the collection. Cloze deck overrides are hidden because the SQLite generation path ignores them. Missing audio keeps the original sound marker with no playable track.
- Reviewer local audio and TTS: `apps/anki/test/reviewer_card_audio_test.dart` and `reviewer_tts_test.dart`.
- This unit adds preview consent and per-template overrides. It adds no platform-specific implementation and does not claim full Core template execution, recording, or cross-platform TTS parity.

Generated reviewer hints use manual audio links outside the automatic queue.
Hidden text is skipped for speech and question placeholders stay masked.
The static filter handles hidden attributes, inline display/visibility and
matching embedded CSS rules supported by the Dart HTML selector parser.
It conservatively excludes matching media-query rules regardless of viewport.
External stylesheets, arbitrary selectors, runtime script mutations and full
CSS cascade equivalence remain unverified. Do not use this as a security
boundary for untrusted templates. Preview scripts require explicit consent.

Static Flutter rendering evaluates ordinary screen/all media rules, min/max
width and height (px, em/rem at 16px), and orientation for visibility only.
Other conditional styles, device-specific CSS and complete browser layout
remain unsupported. Conditional directives are removed before flutter_html
rendering because its parser can throw on media queries.
