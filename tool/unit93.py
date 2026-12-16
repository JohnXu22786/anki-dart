#!/usr/bin/env python3
"""Build a deterministic, evidence-qualified Unit 93 parity review overlay."""
import argparse
import xml.etree.ElementTree as ET
import csv
import io
import hashlib
import re
import sys
from collections import Counter
from pathlib import Path
import unit72

ROOT = Path(__file__).resolve().parents[1]
PREFS = ROOT / "docs/UNIT75_PREFERENCES.tsv"

FIELDS = (*unit72.FIELDS, "unit75_match", "legacy_key", "current_storage",
          "review_status", "review_evidence", "limitation", "module_lead", "module_test_lead", "upstream_symbols")

# A lead is deliberately not a feature or platform assertion.
MODULES = {
    "review bindings": (77, "reviewer_screen"),
    "preview": (78, "card_browser_preview_screen"),
    "ink": (78, "reviewer_screen"),
    "decks study options": (76, "deck_picker_screen"),
    "browser batch": (80, "card_browser_screen"),
    "editor": (81, "note_editor_screen"),
    "template": (82, "card_template_editor_screen"),
    "masks": (83, "occlusion_editor"),
    "media empty": (92, "media_check_screen"),
    "files catalog": (86, "import_file"),
    "stats": (88, "local_report"),
    "backup retention": (92, "backup_policy"),
    "official sync": (92, "self_hosted_sync"),
    "recovery": (75, "collection_runtime"),
    "display": (91, "shared_preferences_screen"),
    "reminders": (89, "review_reminder_tap_routing"),
    "system": (90, "deck_shortcut_host"),
    "diagnostics": (92, "deck_picker_screen"),
}
LEADS = {area: pair for names, pair in MODULES.items() for area in names.split()}
AUDIT = "docs/UNIT92_DIAGNOSTICS.md"
CONTROLS = "apps/anki/lib/reviewer_controls.dart"
DOCS = {76: "docs/UNIT76_DECKS_STUDY_OPTIONS_AUDIT.md", 92: AUDIT}
PREVIEW = {"BACK": "previous", "NEXT": "next", "EDIT": "edit", "MARK": "mark",
           "TOGGLE_BACKSIDE_ONLY": "backSideOnly", "REPLAY_AUDIO": "replay"}


# Reviewed slices are keyed by the pinned source path. They never imply
# equivalence of the surrounding file, test class or Android menu state.
MAIN = "AnkiDroid/src/main/java/com/ichi2/anki/"
TEST = "AnkiDroid/src/test/java/com/ichi2/anki/"
SAMPLES = {
    "CardBrowser": ("selectAllIsVisibleWhenCardsInDeck", "card_browser_screen",
                    "_selectAllVisibleRows()", "select all selects every row"),
    "CardTemplateEditor": ("testEditTemplateContents", "card_template_editor_screen",
                           "_activePort.saveNotetypeTemplates", "live preview renders the latest unsaved edit"),
    "ReviewerKeyboardInput": ("whenDisplayingAnswerTyping1AnswersFarLeftButton", "reviewer_screen",
                              "ViewerCommand.ANSWER_AGAIN =>", "default reviewer keyboard binding answers"),
    "mediacheck/MediaCheckViewModel": ("tagMissing reports progress", "media_check_screen",
                                     "widget.provider.tagMissingMediaNotes", "tags notes reported by Core"),
}
ROUTES = {
    "action_save_search": ("card_browser_screen", "widget.controller.addSavedSearch("),
    "action_list_my_searches": ("card_browser_screen", "widget.controller.loadSavedSearches("),
    "action_find_replace": ("collection_card_browser_controller", "service.replaceSelectedText("),
    "action_restore_trash": ("media_check_screen", "widget.provider.restoreMediaTrash"),
}
BROWSER = {MAIN + "CardBrowser.kt", MAIN + "browser/CardBrowserFragment.kt"}


def check_anchor(file, anchor):
    if anchor not in (ROOT / file).read_text(encoding="utf-8"):
        raise ValueError(f"missing anchor {file}#{anchor}")
    return f"{file}#{anchor}"


def route(module, symbol):
    return check_anchor(f"apps/anki/lib/{module}.dart", symbol)


def regression(module, test):
    return check_anchor(f"apps/anki/test/{module}_test.dart", test)


def direct(row):
    kind, source, _, name = unit72.key(row)
    for path, (upstream, module, symbol, test) in SAMPLES.items():
        if ((kind == "source" and source == MAIN + path + ".kt") or
                (kind == "test-source" and source == TEST + path + "Test.kt")):
            return ("related-case", route(module, symbol) + ";" + regression(module, test),
                    f"Compare {path}Test.kt#{upstream}. Related slice only. Assertions and remaining cases unverified.")
    if kind == "action-reference" and source in BROWSER and name in {"action_preview", "action_preview_many"}:
        return ("related-case", route("card_browser_screen", ".loadPreview(selectedRows: selectedRows)") +
                ";" + regression("card_browser_screen", "preview action opens the collection preview route"),
                "Shared route only. Android menu visibility and selection conditions unverified.")
    if kind == "action-reference" and source in BROWSER and name in {"action_save_search", "action_find_replace", "action_list_my_searches"}:
        return "related-case", route(*ROUTES[name]), "No equivalence claim for dynamic visibility."
    if kind == "menu" and row["classification"] == "wired":
        return "route-anchor", route(*ROUTES[name.removeprefix("@+id/")]), "Rechecked call site only."
    if kind == "preference" and row["classification"] == "wired":
        command = name.removeprefix("@string/").removesuffix("_command_key").upper()
        anchor = f"ViewerCommand.{command}"
        return ("route-anchor", route("reviewer_controls", anchor + ":") + ";" +
                route("reviewer_screen", anchor + " =>"), "Label and dispatch mapping only. No automatic preference import.")
    if kind == "command" and row["classification"] == "wired" and source.endswith("/ViewerCommand.kt"):
        anchor = f"ViewerCommand.{name}"
        if name.startswith("TOGGLE_FLAG_") or name == "UNSET_FLAG":
            dispatch = check_anchor("lib/src/reviewer_flag_command_operation.dart", anchor) + ";" + route("reviewer_screen", "reviewerFlagCommandOperation(command)")
        elif name in {"RECORD_VOICE", "SAVE_VOICE"}:
            dispatch = route("reviewer_voice_recording", anchor) + ";" + route("reviewer_screen", "reviewerVoiceCommandOperation(command)")
        else:
            dispatch = route("reviewer_screen", anchor)
        return ("route-anchor", route("reviewer_controls", anchor + ":") + ";" +
                dispatch, "Rechecked control and reviewer references only.")
    return None


OPEN = {
    "action-reference": "Check visibility, enabled state and handler dispatch",
    "background": "Check restart, cancellation and scheduling permissions",
    "choice": "Compare the selected branch and cancel behavior",
    "command": "Compare command availability and persisted key mapping",
    "dialog-builder": "Compare the dynamic items, submit and dismissal",
    "enum-candidate": "Determine whether this enum value has a user-visible route",
    "import-choice": "Verify accepted file types, rejection path and resulting writes",
    "manifest": "Compare host permission or registration and fallback",
    "menu": "Check menu visibility, selection scope and action effects",
    "menu-builder": "Verify dynamically inserted item and click target",
    "option": "Compare default, persistence and change handling",
    "page": "Check route entry, back navigation and retained state",
    "source": "Map upstream behavior and state transitions to the shared implementation",
    "test-source": "Compare fixture setup, assertions and error behavior with Dart coverage",
}


def upstream_symbols(root, row):
    if root is None or row["kind"] not in {"source", "test-source"}:
        return "-"
    data = (root / row["source"]).read_bytes()
    if hashlib.sha256(data).hexdigest() != row["label"]:
        raise ValueError("upstream revision mismatch: " + row["source"])
    # Navigation leads only, not a Kotlin parser or proof of test parity.
    names = re.findall(r"\bfun\s+(`[^`\n]+`|\w+)\s*\(", data.decode())
    return " | ".join(dict.fromkeys(names))[:2000] or "inspect declarations and fixtures"


DECK = {
    "action_deck_rename": "provider.renameDeck(deck, name)",
    "action_deck_delete": "_deleteDeck(",
    "action_check_database": "_checkDatabase(",
    "action_check_media": "_openMediaCheck(",
    "action_empty_cards": "_openEmptyCards(",
    "action_deck_or_study_options": "_editDeckOptions(",
    "action_unbury": "_unburyDeck(",
    "action_rebuild": "DeckPickerAction.rebuildFilteredDeck",
    "action_empty": "DeckPickerAction.emptyFilteredDeck",
    "action_custom_study": "_customStudy(",
    "action_schedule_reminders": "DeckPickerAction.scheduleReminders",
}
# Nearest shared surfaces from the V9 audits. A source-level lead cannot
# establish an individual action handler or upstream test equivalence.
SURFACES = (
    ("DeckPicker DeckPickerFloatingActionMenu contextmenu/DeckPickerMenuContentProvider dialogs/DeckPickerContextMenu StudyOptionsActivity StudyOptionsFragment filtered/FilteredDeckOptionsFragment dialogs/DeckSelectionDialog",
     "deck_picker_screen", "_actionsFor(", "Check deck type, exact IDs, provider gates and refresh."),
    ("CardBrowser browser/CardBrowserFragment browser/BrowserColumnSelectionFragment",
     "card_browser_screen", "class CardBrowserScreen", "Check selected rows, mode changes and stale result handling."),
    ("Reviewer pages/CongratsPage", "reviewer_screen", "class ReviewerScreen", "Compare queue and transition guards before and after grading."),
    ("reviewer/ActionButtonStatus reviewer/ActionButtons preferences/reviewer/ViewerAction preferences/reviewer/ReviewerMenuView",
     "reviewer_controls", "controlLabels(", "Compare control placement, disabled states and gesture conflicts."),
    ("previewer/PreviewerFragment", "card_browser_preview_screen", "class CardBrowserPreviewScreen", "Verify side, index and no scheduling writes."),
    ("DrawingFragment ui/windows/reviewer/whiteboard/WhiteboardFragment", "reviewer_whiteboard", "class ReviewerWhiteboard", "Check stroke lifetime, export and input routing."),
    ("CardTemplateBrowserAppearanceEditor CardTemplateEditor", "card_template_editor_screen", "class CardTemplateEditorScreen", "Compare browser overrides, preview and save after reorder."),
    ("NoteEditorFragment multimedia/MultimediaActivity multimedia/MultimediaImageFragment multimedia/AudioVideoFragment multimedia/audio/AudioRecordingController notetype/NoteTypesAdapter",
     "note_editor_screen", "class NoteEditorScreen", "Verify field mutation, media persistence and cancellation."),
    ("mediacheck/MediaCheckFragment", "media_check_screen", "class MediaCheckScreen", "Check missing references and trash operation availability."),
    ("pages/ImageOcclusion", "occlusion_editor", "class Mask", "Verify geometry, group identity and undo."),
    ("pages/Statistics", "statistics_screen", "class StatisticsScreen", "Compare deck filter and date range on fixed history."),
    ("reviewreminders/ScheduleRemindersFragment", "review_reminders_screen", "class ReviewRemindersScreen", "Check host permission and delivery after closing the app."),
)
SURFACE = {MAIN + path + ".kt": (module, symbol, limit)
           for paths, module, symbol, limit in SURFACES for path in paths.split()}
SURFACE["AnkiDroid/src/main/java/com/ichi2/imagecropper/ImageCropper.kt"] = (
    "occlusion_editor", "class Mask", "Mask transform only. General photo editor parity unverified.")


HANDLERS = {
    "reviewer_whiteboard": {
        "align_bottom": "WhiteboardToolbarAlignment.bottom", "align_left": "WhiteboardToolbarAlignment.left",
        "align_right": "WhiteboardToolbarAlignment.right", "clear": "clearInk(",
        "save": "save(Size size)", "toggle_stylus": "tools.toggleStylusOnlyMode",
    },
    "statistics_screen": {"export_stats": "_exportReport("},
    "note_editor_screen": {"capitalize": "_changeCase(", "save": "_save("},
    "deck_picker_screen": {"add_deck": "_createDeck(", "import": "importer.importFile(",
                           "sync": "provider.syncCollection("},
    "card_browser_screen": {
        "preview_many": "_previewSelected(", "preview": "_previewSelected(",
        "add_note_from_card_browser": "_addNewNote(", "delete_card": "CardBrowserBulkAction.delete",
        "edit_tags": "BrowserBatchKind.addTag", "flag": "_chooseBulkFlag(", "mark_card": "performBulkMarkAction(",
        "save_columns": "saveColumns(", "show_marked": "_editSearchFilters(", "show_suspended": "_editSearchFilters(",
        "suspend_card": "CardBrowserBulkAction.suspend", "toggle_bury": "CardBrowserBulkAction.bury",
        "undo": "_undoLastNoteUpdate(",

        "select_all": "_selectAllVisibleRows()", "edit_note": "_editSelected(",
        "view_card_info": "_openCardInfo(", "change_deck": "BrowserBatchKind.move",
        "change_note_type": "BrowserBatchKind.convert", "export_selected": "BrowserBatchKind.exportNotes",
        "grade_now": "BrowserBatchKind.grade", "reschedule_cards": "BrowserBatchKind.due",
        "reposition_cards": "BrowserBatchKind.reorder", "reset_cards_progress": "BrowserBatchKind.reset",
        "search": "_search(", "search_by_flag": "_editSearchFilters(", "search_by_tag": "_editSearchFilters(",
    },
    "media_check_screen": {"restore_trash": "widget.provider.restoreMediaTrash",
                           "empty_trash": "widget.provider.emptyMediaTrash"},
    "card_template_editor_screen": {
        "confirm": "_save(", "add": "_addTemplate(", "add_deck_override": "_overrides(",
        "card_browser_appearance": "_overrides(", "delete": "_removeTemplate(",
        "insert_field": "_insertField(", "preview": "_preview(", "reposition": "_moveTemplate(",
        "restore_to_default": "_restoreStock(",
    },
}
COMMAND_NAMES = {
    "add_note_reviewer": "ADD_NOTE", "mark_card": "MARK", "replay": "PLAY_MEDIA",
    "replay_media": "PLAY_MEDIA", "reschedule_card": "RESCHEDULE_NOTE",
    "reset_card_progress": "RESET_PROGRESS", "open_deck_options": "DECK_OPTIONS",
    "edit_note": "EDIT", "edit_tags": "TAG",
}


def action_evidence(module, action):
    short = action.removeprefix("action_")
    symbol = HANDLERS.get(module, {}).get(short)
    if symbol:
        evidence = route(module, symbol)
        if symbol in {"BrowserBatchKind.addTag", "BrowserBatchKind.reset", "BrowserBatchKind.reorder", "BrowserBatchKind.move", "BrowserBatchKind.convert"}:
            return "related-case", evidence + ";docs/UNIT80.md", "Core provider required. Verify selection, mode and enabled state separately."
        if short in {"grade_now", "reschedule_cards"}:
            local = "_storage.gradeSelectedNow" if short == "grade_now" else "_storage.setSelectedDueDays"
            return ("related-case", evidence + ";" + route("collection_card_browser_controller", local),
                    "Core and SQLite routes exist. Selection, queue and scheduling restrictions still apply.")
        if symbol == "BrowserBatchKind.exportNotes":
            return "related-case", evidence + ";docs/UNIT80.md", "Notes JSON only. No media, scheduling or review history."
        if short == "export_stats":
            return "related-case", evidence + ";docs/UNIT88.md", "PDF export only. Generation and delivery depend on host support."
        if short == "select_all":
            evidence += ";" + regression(module, "select all selects every row")
        return "related-case", evidence, "Shared alternative only. Check selection, provider availability and source visibility."
    if module in {"reviewer_screen", "reviewer_controls"}:
        if short == "flag":
            return ("related-case", route("reviewer_screen", "reviewerFlagCommandOperation(command)") +
                    ";" + route("reviewer_screen", "controller.setFlag(flag)") +
                    ";" + route("reviewer_screen", "controller.toggleFlag(flag)"),
                    "Color dispatch only. Flag chooser visibility, Android menu placement and color selection unverified.")
        if short in {"bury", "suspend"}:
            prefix = short.upper()
            return ("related-case", route("reviewer_controls", f"ViewerCommand.{prefix}_CARD:") +
                    ";" + route("reviewer_controls", f"ViewerCommand.{prefix}_NOTE:"),
                    "Separate note and card actions. Combined menu placement unverified.")
        command = COMMAND_NAMES.get(short, short.upper())
        anchor = f"ViewerCommand.{command}:"
        if anchor in (ROOT / CONTROLS).read_text(encoding="utf-8"):
            return "related-case", route("reviewer_controls", anchor), "Shared command label only. Android toolbar visibility unverified."
    if module == "occlusion_editor" and short in {"flip_horizontally", "flip_vertically", "rotate"}:
        symbol = {"flip_horizontally": "mirror", "flip_vertically": "invert", "rotate": "rotate"}[short]
        return "related-case", route(module, "MaskTransform." + symbol), "Mask transforms only. General photo cropper unverified."
    if module == "card_browser_preview_screen":
        key = {"back_side_only": "backSideOnly", "edit": "edit", "flag": "flag", "mark": "mark"}.get(short)
        if key:
            return "related-case", route("reviewer_controls", f"'{key}': s."), "Preview binding only. Verify toolbar state."
    return None


def audited_surface(row):
    kind, source, occurrence, name = unit72.key(row)
    if kind not in {"source", "action-reference", "menu", "test-source"}:
        return None
    if name in {"action_restore_default", "@+id/action_restore_default"} and source.endswith(
            ("/CardTemplateBrowserAppearanceEditor.kt", "/card_template_browser_appearance_editor.xml")):
        return ("related-case", route("card_template_editor_screen", "_overrides("),
                "Edit browser formats manually. One-step browser reset unverified. Do not restore the whole note type.")
    target = SURFACE.get(source)
    if kind == "menu":
        owner = {
            "card_browser": "browser/CardBrowserFragment", "card_browser_multiselect": "browser/CardBrowserFragment",
            "card_template_editor": "CardTemplateEditor", "card_template_browser_appearance_editor": "CardTemplateBrowserAppearanceEditor",
            "reviewer": "Reviewer", "previewer": "previewer/PreviewerFragment", "deck_picker": "DeckPicker",
            "statistics": "pages/Statistics", "note_editor": "NoteEditorFragment",
            "image_occlusion": "pages/ImageOcclusion", "image_cropper_menu": "pages/ImageOcclusion",
            "whiteboard": "ui/windows/reviewer/whiteboard/WhiteboardFragment",
            "drawing_fragment_menu": "DrawingFragment", "browser_column_selection": "browser/BrowserColumnSelectionFragment",
            "deck_picker_dialog_menu": "DeckPicker", "activity_study_options": "StudyOptionsActivity",
            "schedule_reminders": "reviewreminders/ScheduleRemindersFragment",
            "media_check_menu": "mediacheck/MediaCheckFragment",
        }.get(Path(source).stem)
        if owner:
            target = SURFACE[MAIN + owner + ".kt"]
    if kind == "test-source" and source.startswith(TEST) and source.endswith("Test.kt"):
        target = SURFACE.get(MAIN + source[len(TEST):-7] + ".kt")
    deck_menu = kind == "menu" and source.endswith("/study_options_fragment.xml")
    if not target and not deck_menu:
        return None
    action = name.removeprefix("@+id/")
    if target and kind in {"menu", "action-reference"}:
        evidence = action_evidence(target[0], action)
        if evidence:
            return evidence
    if (deck_menu or target[0] == "deck_picker_screen") and action in DECK:
        evidence = route("deck_picker_screen", DECK[action])
        if action == "action_deck_rename":
            evidence += ";" + regression("deck_picker_screen", "rename dialog validates names and refreshes")
        return "related-case", evidence, "Deck context alternative. Compare upstream visibility and provider capability."
    if deck_menu or kind == "menu":
        return None
    module, symbol, limit = target
    return "surface-only", route(module, symbol), f"{name}@{occurrence}: {limit} Exact behavior unverified."


def dart_references(rows):
    """First exact lexical hit per input symbol in shared code and tests.

    Neither a hit nor its absence proves equivalence across languages.
    """
    symbols = {row["identifier"].split("/")[-1].split(".")[-1] for row in rows}
    found = {}
    for category in ("lib", "test"):
        folders = [ROOT / category, ROOT / "apps/anki" / category]
        folders += sorted((ROOT / "packages").glob(f"*/{category}"))
        pending = set(symbols)
        for folder in folders:
            for path in sorted(folder.rglob("*.dart")):
                if "l10n" in path.parts or path.name.endswith((".pb.dart", ".g.dart")):
                    continue
                text = path.read_text(encoding="utf-8")
                hits = pending.intersection(re.findall(r"[A-Za-z_]\w*", text))
                for symbol in sorted(hits):
                    found.setdefault(symbol, []).append(f"{path.relative_to(ROOT)}#{symbol}")
                pending.difference_update(hits)
    return found


# Exact tested bounds to compare against. These do not assert that an
# arbitrary upstream function in the same area has the same semantics.
BOUNDS = {
    "reminders": ("review_reminder_service", "schema v1 data migrates when loaded", "No Android Room schema or delivery guarantee."),
    "backup retention": ("backup_policy", "native weekly buckets match Core", "Estimates only. No damaged-copy recovery assertion."),
    "options": ("deck_options_editor", "FSRS scheduler toggle is a saveable", "Draft handling does not establish scheduler equivalence."),
    "decks study": ("deck_picker_reviewer_route", "opens Reviewer with the exact selected deck ID", "No Android tablet layout comparison."),
    "display": ("shared_preferences_screen", "legacy reviewer display keys are fallback-only", "Only selected legacy display keys are read."),
    "system": ("deck_shortcut_host", "reports Android capability and sends exact shortcut fields", "Shortcut host mock only. Android OS callbacks and corresponding native host integrations untested."),
    "review": ("reviewer_screen", "supported final rating can be undone", "No full queue or scheduler equivalence assertion."),
    "bindings": ("reviewer_screen", "default reviewer keyboard binding answers", "No physical device keycode comparison."),
    "ink": ("reviewer_screen", "whiteboard consumes gestures", "Session-only drawing. Stylus hardware untested."),
    "preview": ("card_browser_preview_screen", "one-card preview renders HTML", "External scripts and host plugins not guaranteed."),
    "template": ("card_template_editor_screen", "live preview renders the latest unsaved edit", "Static CSS and speech handling are bounded. External stylesheets unverified."),
    "masks": ("occlusion_editor", "grouped masks follow image rotation", "Text label and animated image transformations limited."),
    "media": ("media_check_screen", "local purge requires preview", "Not a proof of safe handling of arbitrary dynamic references."),
    "empty": ("empty_cards_screen", "preserves notes on confirmation", "Core report only. SQLite coverage unverified."),
    "browser": ("card_browser_screen", "select all selects every row", "Loaded result scope only. Search grammar not exhaustively compared."),
    "batch": ("reviewer_screen", "review change scope, invalid days", "Core-only bulk mutations cannot be assumed on Web SQLite."),
    "files catalog": ("core_backend_integration", "native Core roundtrips APKG media", "Native file transfer only. Direct catalog download unsupported."),
    "sync official": ("self_hosted_sync", "transfers a note and image", "Self-hosted only. No AnkiWeb authorization or browser background delivery verified."),
    "editor": ("note_editor_screen", "case actions leave bare occlusion filenames intact", "No Android intent or clipboard equivalence assertion."),
    "recovery": ("collection_runtime", "profile open reuses, switches", "No device storage corruption simulation."),
    "stats": ("local_report", "unfiltered report retains history", "History subset only. Not all Core graphs on SQLite."),
}
BOUND = {area: data for areas, data in BOUNDS.items() for area in areas.split()}


def unresolved(row, references):
    kind, source, occurrence, name = unit72.key(row)
    symbol = name.split("/")[-1].split(".")[-1]
    hit = references.get(symbol)
    evidence = ";".join(hit) if hit else row["evidence"]
    gap = ("Exact identifier lead only. No checked call or assertion." if hit else
           "No identical symbol in scanned Dart code or tests. Renamed equivalents remain possible.")
    if kind == "test-source" and "/androidTest/" in source:
        gap += " Android instrumentation and device assertions require an Android runner."
    if kind in {"background", "manifest"}:
        gap += " No verified host registration or lifecycle delivery on the six targets."
    if row["area"] in BOUND:
        module, test, limit = BOUND[row["area"]]
        evidence += ";area-only:" + regression(module, test)
        gap += " Area boundary only: " + limit
    detail = f"{Path(source).name}@{occurrence} {name}: {gap} {OPEN[kind]}."
    return row["classification"], evidence, detail


BUILDERS = {
    "CustomActionModeCallback": "No Android contextual text menu bridge verified.",
    "ReadText": "Voice locale chooser depends on installed speech engines.",
    "CardSideSelectionDialog": "Front/back selection and cancel semantics unverified.",
    "DatabaseErrorDialog": "Backup picker ordering and recovery confirmation differ by provider.",
    "FieldSelectionDialog": "No comparison of field order and returned index.",
    "ImportFileSelectionFragment": "File picker and import capability depend on host.",
    "NoteTypeFieldEditorContextMenu": "Destructive field operations require separate confirmation checks.",
    "ControlsSettingsFragment": "Manual binding chooser only. No Android keycode import.",
    "AsyncDialogs": "Generic multi-choice helper. Verify individual callers and cancellation.",
    "ListPreferenceTrait": "Generic single-choice helper. Preference-specific writes unverified.",
    "AlertDialogFacade": "Generic item dialog. No one-to-one Flutter facade required.",
}
BUILDER_ITEMS = {
    ("Toolbar", "297"): "HTML font size presets unverified.",
    ("Toolbar", "316"): "Heading list and generated HTML unverified.",
    ("Toolbar", "332"): "Toolbar label order and resulting markup unverified.",
    ("ManageSpaceFragment", "249"): "Unused media defaults to all selected upstream. No equivalent default verified.",
    ("ManageSpaceFragment", "279"): "Backup deletion defaults to none selected upstream. Compare retention safeguards.",
}


def builder(row):
    _, source, occurrence, name = unit72.key(row)
    if source == MAIN + "CardTemplateEditor.kt" and occurrence == "847" and "insertFieldId" in row["label"]:
        return ("related-case", route("card_template_editor_screen", "_insertField(") + ";" +
                regression("card_template_editor_screen", "card-template-insert-field"),
                "Flutter insert-field control. Accessibility test only. Dynamic item order unverified.")
    if source in SURFACE:
        module, symbol, gap = SURFACE[source]
        return "surface-only", route(module, symbol), f"{row['label']}: {gap} Builder ordering unverified."
    gap = BUILDER_ITEMS.get((name, occurrence)) or BUILDERS[name]
    return "builder-open", row["evidence"], f"{source}@{occurrence}: {gap}"


MANIFEST = "apps/anki/android/app/src/main/AndroidManifest.xml"


ANDROID_CASES = {
    "CardBrowserDeepLinkTest CardBrowserLaunchOptionsTest IntentHandler IntentHandlerTest": (90, "Dart parses browser search. No Android URI filter or verified external back stack."),
    "NoteEditorIntentTest IntentHandler2": (90, "In-app editing only. Android SEND and CREATE_FLASHCARD receivers absent."),
    "ContentProviderTest CardContentProvider": (90, "No compatible external Android collection provider API established."),
    "ACRATest": (92, "No equivalent ACRA crash submission. No old consent inherited."),
    "DeckOptionsTest FilteredDeckOptionsTest StudyOptionsFragment": (76, "Shared deck context actions only. Native fragment hierarchy and tablet presentation unverified."),
    "FieldEditLineTest NoteEditorTabOrderTest NoteEditorTest NoteTypeFieldEditorContextMenuTest NoteEditorFragment": (81, "Flutter editor. Android IME, tab traversal and context menu order not compared on devices."),
    "ReviewerFragmentScrollTest ReviewerFragmentTest ReviewerTest PeripheralKeymapTest MockReviewerUi": (77, "Shared dispatch. Android physical keys, fragment callbacks and device scrolling unverified."),
    "TtsVoicesTest SoundTest WebViewUtils WebViewUtilsTest": (82, "Engine voice selection, audio focus and embedded WebView behavior require native host tests."),
    "CollectionPathMismatchRecoveryTest DatabaseCorruptDialogTest NewCollectionPathTestRunner GrantAllFilesAccessRule": (90, "Private collection storage. Android legacy path migration and broad storage grants not reproduced."),
    "ReviewRemindersTest NotificationChannelTest": (89, "OS notification channels and delivery after process death need device verification."),
    "DownloadFileTest": (86, "User-selected import only. No direct shared catalog download handler."),
    "PreferencesNavigationTest": (75, "Flutter settings groups differ. Android fragment back stack not reproduced."),
    "PagesTest LayoutValidationTest BrowserOptionsDialogTest": (91, "Flutter widget layout only. Device accessibility and screenshot equivalence unverified."),
    "BackendSetupIntegrationTest CollectionTest DBTest MediaTest NotetypeTest DatabaseUtils CollectionUtils": (72, "Pinned Core and SQLite fixtures do not exercise Android instrumentation or native packaging."),
}
ANDROID_LIMITS = {name: (unit, gap) for names, (unit, gap) in ANDROID_CASES.items() for name in names.split()}


def android_case(row):
    name = row["identifier"]
    unit, gap = ANDROID_LIMITS.get(name, (72, "Android test harness, resource or helper. No matching instrumented runner assertion."))
    doc = DOCS.get(unit, f"docs/UNIT{unit}.md" if unit != 72 else "docs/UNIT72_PARITY.md")
    require_file(doc)
    if name in {"CardBrowserDeepLinkTest", "CardBrowserLaunchOptionsTest"}:
        doc += ";" + check_anchor("lib/src/browser_launch_options.dart", "browserDeepLinkSearchFromUriString")
        require_file("test/browser_launch_options_test.dart")
        doc += ";test/browser_launch_options_test.dart"
    return "limited-host", doc, f"{name}: {gap} No cross-platform runtime result inferred."


def enum_review(row):
    name = row["identifier"]
    family, _, value = name.partition(".")
    if name == "ToggleSelectionState.SELECT_ALL":
        return ("related-case", route("card_browser_screen", "_selectAllVisibleRows()") + ";" +
                regression("card_browser_screen", "select all selects every row"),
                "Loaded valid rows only. Excludes errors and unloaded results.")
    if name == "ToggleSelectionState.SELECT_NONE":
        return "surface-only", route("card_browser_screen", "_selectedRows.clear()"), "Selection reset exists. Dedicated select-none entry unverified."
    if family in {"CardBrowserColumn", "ColumnType", "ColumnUsage"}:
        return "surface-only", route("card_browser_screen", "_openColumnOptions("), f"Column options only. Projection and sorting of {value} unverified."
    if family in {"SaveSearchResult", "UserMessage"} and "Search" in row["source"]:
        return "surface-only", route("card_browser_screen", "_showSavedSearches("), f"Saved-search interface only. Message {value} unverified."
    if family in {"CardState", "SortDirection"}:
        return "surface-only", route("card_browser_screen", "_sort(" if family == "SortDirection" else "_editSearchFilters("), f"Verify {value} serialization and result order."
    if family == "DeckPickerContextMenuOption":
        return "surface-only", route("deck_picker_screen", "_actionsFor("), f"Deck context actions depend on deck kind and providers. {value} menu state unverified."
    if family == "Gesture":
        return "surface-only", route("reviewer_controls", "controlGestures"), f"Verify {value} recognition, physical input and conflict priority."
    if family == "Flag":
        return "surface-only", route("reviewer_screen", "reviewerFlagCommandOperation(command)"), f"Review flag dispatch only. {value} color and context unverified."
    if family in {"Grade", "Ease", "AnswerAction", "AutomaticAnswerAction"}:
        return "surface-only", route("reviewer_screen", "_executeCommand("), f"Manual reviewer dispatch only. Check {value} ordinal and automatic timing."
    if family == "LinkAction":
        return "limited-host", "docs/UNIT92_DIAGNOSTICS.md", f"No event telemetry equivalence for {value}. Independent user navigation unverified."
    return None


def review(row, controls, references, declarations):
    widget = row["identifier"].split(".")[-1].removesuffix("Test")
    if row["kind"] in {"manifest", "source", "page", "test-source"} and widget in {
        "AddNoteWidget", "DeckPickerWidget", "CardAnalysisWidget",
        "DeckPickerWidgetConfig", "CardAnalysisWidgetConfig",
    }:
        target = widget + ("Activity" if widget.endswith("Config") else "Provider")
        host = "apps/anki/android/app/src/main/kotlin/net/anki/anki_app/AndroidHomeWidgets.kt"
        proof = check_anchor(host, "class " + target + " :") + ";" + check_anchor(MANIFEST, 'android:name=".' + target + '"')
        return ("limited-host", proof, f"{widget}: renamed Android-only host. Launcher dispatch, configuration, upstream assertions and other platforms unverified.")
    if row["kind"] == "enum-candidate":
        return enum_review(row) or unresolved(row, references)
    if row["kind"] in {"source", "test-source"}:
        name = row["identifier"]
        if name in {"CsvImporter", "CsvImporterScreenshotTest", "CsvImporterDestination"}:
            return ("related-case", regression("import_file", "TSV files use the CSV import pipeline") +
                    ";" + regression("import_file", "large CSV streams remain available to the native importer"),
                    "Shared file classification and native streaming only. No Android screenshot assertion, Web stream parity or visual importer comparison.")
        if name in {"Undo", "BackendUndo"}:
            return ("related-case", route("reviewer_screen", "ReviewerViewActionOperation.undo => controller.undo") +
                    ";" + regression("reviewer_screen", "supported final rating can be undone by touch"),
                    "Final review undo only. Other operation histories, process restart and Android undo labels unverified.")
        if name.endswith("ScreenshotTest"):
            return ("limited-host", "docs/UNIT91.md", f"{name}: Flutter widget checks do not compare the Android screenshot baseline. No per-platform image comparison.")
    if row["kind"] == "manifest":
        pair = (row["label"], row["identifier"])
        found = pair in declarations
        return ("manifest-match" if found else "manifest-unmatched", MANIFEST,
                f"Android main manifest: {pair[0]} {pair[1]} exact name {'present' if found else 'absent'}. "
                "Merged manifest, component ownership, runtime grants, dispatch and other platforms unverified.")
    if row["area"] == "ink" and row["classification"] == "unverified" and row["kind"] in {"page", "source", "test-source", "menu"}:
        item = row["identifier"].removesuffix("Test")
        symbol, gap = "class ReviewerWhiteboard", "Session drawing only. No cross-session repository verification."
        if item in {"WhiteboardPenColor", "ColorPickerDialog", "BrushAdapter", "WhiteboardDefaultForegroundColor"}:
            symbol, gap = "tools.updateBrushColor(value)", "Fixed palette, session only. No old brush color import or theme-default parity."
        elif item == "WhiteBoardWidthDialog":
            symbol, gap = "tools.setActiveStrokeWidth(width)", "Five preset widths only. No arbitrary width dialog."
        elif item == "EraserButton":
            symbol, gap = "tools.toggleEraser(", "Eraser toggle only. Device gesture semantics unverified."
        elif "MultiTouch" in item:
            symbol, gap = "onPointerDown:", "Single active stroke. Hardware multitouch equivalence unverified."
        elif "align" in item or item == "WhiteboardToolbar":
            symbol, gap = "tools.setToolbarAlignment(v)", "Bottom, physical left or right for this session only."
        elif item in {"WhiteboardAction", "WhiteboardControlPreference", "WhiteboardGesturePicker"}:
            return "surface-only", route("reviewer_controls", "group('board'"), "Manual shortcuts only. Android gesture import unverified."
        return "surface-only", route("reviewer_whiteboard", symbol), gap
    if row["kind"] in {"source", "test-source", "page"} and "/anki/browser/search/" in row["source"]:
        name = row["identifier"]
        symbol = "_searchRequest("
        case = "browser search submits on Enter and skips IME composition"
        gap = "Post-submit dismissal, history selection and append spacing unverified."
        if name == "SelectAdvancedSearchFragment":
            return ("surface-only", route("card_browser_screen", "_insertAdvancedFieldSearch("),
                    "Advanced field insertion only. No verified equivalent for the advanced search selector page.")
        if name in {"AdvancedSearchFragment", "AdvancedSearchFieldsTab"}:
            symbol, case = "_insertAdvancedFieldSearch(", "advanced field search inserts a selected field query"
            gap = "Field insertion only. Full tab choices, custom operators and Android draft restoration unverified."
        elif "SavedSearch" in name:
            symbol, case = "_showSavedSearches(", "saved search can be applied without submitting"
            gap = "Migration of stored names and queries unverified."
        elif name.startswith(("CardState", "Flags", "SearchFilters")):
            symbol, case = "_editSearchFilters(", "filter choices show flag and card-state labels"
            gap = "Card-state serialization and Android sheet layout unverified."
        elif name.startswith("Sort"):
            symbol = "_sort("
            case = "successful sort refreshes invalidated undo availability"
            gap = "Collation, column persistence and Android sheet layout unverified."
        elif name.removesuffix("Test") not in {"CardBrowserSearchViewModel", "StandardSearchFragment", "SearchRequest", "SearchString"}:
            return unresolved(row, references)
        return ("related-case", route("card_browser_screen", symbol) + ";" + regression("card_browser_screen", case),
                "Flutter host widget only. " + gap + " No six-host search engine or input-method comparison.")
    if row["kind"] in {"menu-builder", "dialog-builder"}:
        return builder(row)
    if row["source"] in {MAIN + "reviewreminders/ReviewRemindersDatabase.kt",
                         TEST + "reviewreminders/ReviewRemindersDatabaseTest.kt"}:
        return ("related-case", route("review_reminder_service", "class ReviewReminderService") +
                ";" + regression("review_reminder_service", "persists global and deck reminders separately") +
                ";" + regression("review_reminder_service", "schema v1 data migrates when loaded"),
                "Profile-level persistence and v1 migration only. Android database transactions, ID allocation and physical upgrade unverified.")
    if row["source"] in {TEST + "DeckPickerImportTest.kt",
                         "AnkiDroid/src/androidTest/java/com/ichi2/anki/DeckPickerImportTest.kt"}:
        return ("related-case", regression("deck_picker_screen", "repository.importedFiles, ['deck.apkg']"),
                "Flutter picker cancel, byte handoff and reload tested with a fake provider. Android pending confirmation across delayed startup, tablet launch and picker return unverified.")
    if row["source"] in {MAIN + "BackupManager.kt", TEST + "BackupManagerSimpleTest.kt"}:
        return ("related-case", regression("backup_policy", "native estimate keeps recent copies") +
                ";" + regression("backup_policy", "native weekly buckets match Core") +
                ";" + regression("backup_policy", "never previews deletion of the only good backup"),
                "Native calendar retention estimate and snapshot preview protection only. Android timestamp formatting, parsing and getBackups listing assertions unverified. No equivalent Web file listing.")
    if row["source"] in {MAIN + "worker/SyncWorker.kt", MAIN + "worker/SyncMediaWorker.kt",
                         TEST + "worker/SyncWorkerTest.kt", TEST + "worker/SyncMediaWorkerTest.kt"}:
        return ("limited-host", regression("self_hosted_sync", "transfers a note and image"),
                "Core profile transfer only. Android worker assertions unverified. Android WorkManager foreground notifications, cancellation and process restart untested. No equivalent iOS or desktop job verified. Web snapshots require an explicit service.")
    if row["source"] == "AnkiDroid/src/androidTest/java/com/ichi2/anki/DeckPickerTest.kt":
        return ("limited-host", route("deck_picker_screen", "_editDeckOptions("),
                "Shared deck context action. Android counts-layout tap and tablet split-pane assertions require instrumentation. Other hosts have no verified equivalent layout.")

    if row["kind"] in {"source", "test-source"} and (
            "/androidTest/" in row["source"] or row["identifier"] in ANDROID_LIMITS):
        return android_case(row)
    checked = direct(row)
    if checked:
        return checked
    kind, source, _, name = unit72.key(row)
    old = row["classification"]
    if (kind == "action-reference" and re.fullmatch(r"user_action_[1-9]", name)) or (
            kind == "preference" and re.fullmatch(r"@string/custom_button_user_action_[1-9]_key", name)):
        return "script-restricted", AUDIT, "All targets: no template userAction execution. Safe button slots only."
    if old == "excluded":
        return "excluded", AUDIT, "No template userAction execution. Safe button slots only."
    if old == "platform-limited":
        if name == "@string/sync_account_key":
            limit = "Official service authorization unverified. Self-hosted sync only."
        elif kind == "preference":
            limit = "Native Core retention is opt-in. Web snapshot limits differ."
        elif name == "@+id/action_empty_trash":
            limit = "Confirmed purge depends on provider capability."
        else:
            return action_evidence("card_browser_screen", name.removeprefix("@+id/"))
        return "limited", AUDIT, limit
    surface = audited_surface(row)
    if surface:
        return surface
    if kind == "command":
        if source.endswith("/WhiteboardAction.kt"):
            anchor = f"'{name}': s.board"
            scope = "Manual drawing shortcuts only."
        elif source.endswith("/PreviewerAction.kt"):
            target = PREVIEW.get(name, "flag" if "FLAG" in name else None)
            anchor = f"'{target}': s."
            scope = "Shared flag chooser, not a direct color binding." if target == "flag" else "Preview scope only."
        else:
            command = "TOGGLE_" + name if name.startswith("FLAG_") and name != "FLAG_MENU" else name
            anchor = f"ViewerCommand.{command}:"
            scope = ("Reset requires Core." if command == "RESET_PROGRESS" else
                     "Control label only. Verify actual dispatch, host and input mode separately.")
        if anchor in controls:
            return "control-entry", f"{CONTROLS}#{anchor}", scope
    if old == "unreachable-from-settings":
        return "alternative", AUDIT, "Manual mapping. No verified import of old bindings."
    if kind == "preference" and (source.endswith("/preferences_developer_options.xml") or
            name in {"@string/error_reporting_mode_key", "@string/analytics_opt_in_key"}):
        return "policy-reviewed", AUDIT, "No developer toggle parity or consent import."
    if old == "wired":
        return "prior-wiring", row["evidence"], "Prior wiring evidence only. No per-host promotion."
    if kind == "preference":
        return "inventory-only", "docs/UNIT75_PREFERENCES.tsv", "Exact source match does not establish migration or runtime behavior."
    return unresolved(row, references)


def require_file(path):
    if path != "-" and not (ROOT / path).is_file():
        raise ValueError(f"missing evidence: {path}")


def build(upstream=None):
    data = unit72.build(*(unit72.read(p) for p in (unit72.INVENTORY, unit72.GAPS, unit72.OVERLAY)))
    rows = list(csv.DictReader(data.decode().splitlines(), delimiter="\t"))
    prefs = unit72.read(PREFS)
    pref_index = {}
    for pref in prefs:
        key = (pref["source"], pref["occurrence"], pref["ref"])
        if key in pref_index:
            raise ValueError(f"duplicate Unit75 locator: {key}")
        pref_index[key] = pref
    controls = (ROOT / CONTROLS).read_text(encoding="utf-8")
    declarations = {(item.tag, item.get("{http://schemas.android.com/apk/res/android}name"))
                    for item in ET.parse(ROOT / MANIFEST).iter()}
    references = dart_references(rows)
    for row in rows:
        row["upstream_symbols"] = upstream_symbols(upstream, row)
        pref = row["kind"] == "preference"
        key = (row["source"], row["occurrence"], row["identifier"])
        matched = pref_index.pop(key) if pref else {}
        row["unit75_match"] = "exact" if pref else "-"
        row["legacy_key"] = matched.get("key", "-")
        row["current_storage"] = matched.get("dartStorage", "-")
        row["review_status"], row["review_evidence"], row["limitation"] = review(row, controls, references, declarations)
        unit, test = LEADS.get(row["area"], (72, None))
        row["module_lead"] = DOCS.get(unit, f"docs/UNIT{unit}.md") if test else "docs/UNIT72_PARITY.md"
        row["module_test_lead"] = f"apps/anki/test/{test}_test.dart" if test else "-"
        for field in ("feature_path", "service_path", "test_path", "module_lead", "module_test_lead"):
            require_file(row[field])
    if pref_index or len(prefs) != 289:
        raise ValueError("incomplete preference join")
    if len(rows) != 3242 or len({unit72.key(row) for row in rows}) != 3242:
        raise ValueError("overlay must retain all 3242 unique locators")
    out = io.StringIO(newline="")
    writer = csv.DictWriter(out, fieldnames=FIELDS, delimiter="\t", lineterminator="\n", extrasaction="raise")
    writer.writeheader()
    writer.writerows(rows)
    return out.getvalue().encode("utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--upstream", type=Path)
    args = parser.parse_args()
    payload = build(args.upstream)
    if args.check:
        rows = list(csv.DictReader(payload.decode().splitlines(), delimiter="\t"))
        counts = Counter(row["review_status"] for row in rows)
        print(f"{len(rows)} unique rows, 289 exact preferences", sorted(counts.items()))
    else:
        sys.stdout.buffer.write(payload)


if __name__ == "__main__":
    main()
