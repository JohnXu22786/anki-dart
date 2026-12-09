#!/usr/bin/env python3
# Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the checked-in AnkiDroid-to-Flutter localization evidence inventory.

Only exact English value matches with a unique Android resource, or an existing
explicit source mapping, are treated as mapped. Other app keys remain
unresolved until a source owner can be established; this tool never guesses a
resource from similar wording.
"""

from __future__ import annotations

import hashlib
import argparse
import json
import re
import subprocess
import sys
import unicodedata
import xml.etree.ElementTree as ET
from collections import defaultdict
from pathlib import Path


ROOT = Path(__file__).resolve().parents[3]
APP = ROOT / "apps/anki"
DEFAULT_SOURCE_CHECKOUT = Path("/workspace/anki-android-upstream")
DEFAULT_CORE_CHECKOUT = Path("/workspace/anki-core-upstream")
ARB_DIR = APP / "lib/l10n"
MANIFEST = APP / "test/data/full_locale_coverage_manifest.json"
SOURCE_FILES = (
    "01-core.xml",
    "02-strings.xml",
    "03-dialogs.xml",
    "04-network.xml",
    "05-feedback.xml",
    "06-statistics.xml",
    "07-cardbrowser.xml",
    "08-widget.xml",
    "09-backup.xml",
    "10-preferences.xml",
    "11-arrays.xml",
    "12-dont-translate.xml",
    "16-multimedia-editor.xml",
    "17-model-manager.xml",
    "18-standard-models.xml",
    "20-search-preference.xml",
)
EXISTING_MANIFESTS = (
    "note_editor_localization_manifest.json",
    "reviewer_source_localization_manifest.json",
    "deck_picker_shortcut_localization_manifest.json",
    "template_editor_localization_manifest.json",
)
SOURCE_COMMIT = "d9bf072f814a0c37d30a694192593b31ff2df875"
CORE_COMMIT = "e64c6b1aee3e8d668fb8bbe084beada8e070d985"
CORE_I18N_COMMIT = "af7c60d7f1aa1b831eb3b893558e4c625309ac2b"
CORE_BACKEND_VERSION = "0.1.68-anki26.05"
CORE_MANUAL_MAPPINGS = {
    # Unit16 additions for routes landed by the source migration. Each entry
    # points at the pinned Core message used by the equivalent route concept.
    "cardInfoFirstReview": {
        "module": "card-stats.ftl",
        "message": "card-stats-first-review",
        "reason": "Flutter Card Info's first-review date is the same card statistic labeled First Review by Core card-stats.ftl; the only English difference is capitalization.",
    },
    "cardInfoAdded": {
        "module": "card-stats.ftl",
        "message": "card-stats-added",
        "reason": "Flutter Card Info's added date is the same card statistic labeled Added by Core card-stats.ftl.",
    },
    "cardInfoLatestReview": {
        "module": "card-stats.ftl",
        "message": "card-stats-latest-review",
        "reason": "Flutter Card Info's latest-review date is the same card statistic labeled Latest Review by Core card-stats.ftl; the only English difference is capitalization.",
    },
    "cardInfoDueDate": {
        "module": "statistics.ftl",
        "message": "statistics-due-date",
        "reason": "Flutter Card Info labels the due date of this card; Core statistics.ftl uses Due for the same scheduling date concept. The adjacent value is formatted as a date in Flutter.",
    },
    "cardInfoStatsInterval": {
        "module": "card-stats.ftl",
        "message": "card-stats-interval",
        "reason": "Flutter Card Info's Statistics interval field is Core card-stats.ftl's Interval statistic; Flutter adds Statistics to distinguish this table value from the scheduling interval above.",
    },
    "cardInfoEase": {
        "module": "card-stats.ftl",
        "message": "card-stats-ease",
        "reason": "Flutter Card Info's ease field is the same per-card ease statistic labeled Ease by Core card-stats.ftl.",
    },
    "cardInfoStatsReviews": {
        "module": "card-stats.ftl",
        "message": "card-stats-review-count",
        "reason": "Flutter Card Info's statistics review count is the same review-count field labeled Reviews by Core card-stats.ftl; Flutter adds Statistics to distinguish it from the history section.",
    },
    "cardInfoStatsLapses": {
        "module": "card-stats.ftl",
        "message": "card-stats-lapse-count",
        "reason": "Flutter Card Info's statistics lapse count is the same lapse-count field labeled Lapses by Core card-stats.ftl; Flutter adds Statistics to distinguish it from the history section.",
    },
    "cardInfoTotalTime": {
        "module": "card-stats.ftl",
        "message": "card-stats-total-time",
        "reason": "Flutter Card Info reports this card's total answer time, the same statistic labeled Total Time by Core card-stats.ftl. The Flutter wording makes explicit that the duration is answer time.",
    },
    "cardInfoStatsType": {
        "module": "card-stats.ftl",
        "message": "card-stats-card-template",
        "reason": "Flutter Card Info displays the human-readable card template/type in this field; Core card-stats.ftl labels that same field Card Type.",
    },
    "cardInfoNotetype": {
        "module": "card-stats.ftl",
        "message": "card-stats-note-type",
        "reason": "Flutter Card Info's note type field is the same card statistic labeled Note Type by Core card-stats.ftl.",
    },
    "mediaCheck": {
        "module": "media-check.ftl",
        "message": "media-check-window-title",
        "reason": "Flutter's Media Check route is the same tool named Check Media by Core media-check.ftl; the feature name is inverted in English, while the localized tool title remains the same concept.",
    },
    "mediaCheckDeleteUnused": {
        "module": "media-check.ftl",
        "message": "media-check-delete-unused",
        "reason": "Flutter's action moves unused media to trash; Core media-check.ftl's Delete Unused action is the equivalent source operation, which Core implements as moving those files to trash.",
    },
    "mediaCheckRestoreTrash": {
        "module": "media-check.ftl",
        "message": "media-check-restore-trash",
        "reason": "Flutter's restore-trash action restores deleted media; Core media-check.ftl's Restore Deleted action is the same trash restoration operation.",
    },
    "mediaCheckEmptyTrash": {
        "module": "media-check.ftl",
        "message": "media-check-empty-trash",
        "reason": "Flutter's empty-trash action permanently removes trashed media; Core media-check.ftl provides the same Empty Trash action.",
    },
    "mediaCheckTagMissing": {
        "module": "media-check.ftl",
        "message": "media-check-add-tag",
        "reason": "Flutter's action tags notes that reference missing media; Core media-check.ftl labels the corresponding operation Tag Missing.",
    },
    "mediaCheckRetry": {
        "module": "media-check.ftl",
        "message": "media-check-check-media-action",
        "reason": "Flutter's retry action reruns Media Check after an error; Core media-check.ftl uses Check Media for the same operation.",
    },
    "emptyCardsTitle": {
        "module": "empty-cards.ftl",
        "message": "empty-cards-window-title",
        "reason": "Flutter's Empty Cards route is the same tool named Empty Cards by Core empty-cards.ftl.",
    },
    "emptyCardsNotFound": {
        "module": "empty-cards.ftl",
        "message": "empty-cards-not-found",
        "reason": "Flutter's empty-result state reports that no empty cards were found; Core empty-cards.ftl has the same no-results state, with only terminal punctuation differing.",
    },
    "emptyCardsDelete": {
        "module": "empty-cards.ftl",
        "message": "empty-cards-delete-empty-cards",
        "reason": "Flutter's destructive action deletes empty cards; Core empty-cards.ftl provides the same Delete Empty Cards action.",
    },
    "emptyCardsDeleting": {
        "module": "empty-cards.ftl",
        "message": "empty-cards-deleting",
        "reason": "Flutter's progress state reports that empty cards are being deleted; Core empty-cards.ftl provides the same deleting state, with an ellipsis style difference.",
    },
    "statisticsToday": {
        "module": "statistics.ftl",
        "message": "statistics-today-title",
        "reason": "Flutter's report period label Today is the same statistics period label in Core statistics.ftl.",
    },
    "statisticsPeriodWeek": {
        "module": "statistics.ftl",
        "message": "statistics-true-retention-week",
        "reason": "Flutter's Week report period selects the same last-week range labeled Last week by Core statistics.ftl; the Flutter period selector supplies the time-window context.",
    },
    "statisticsPeriodMonth": {
        "module": "statistics.ftl",
        "message": "statistics-true-retention-month",
        "reason": "Flutter's Month report period selects the same last-month range labeled Last month by Core statistics.ftl; the Flutter period selector supplies the time-window context.",
    },
    "statisticsPeriodYear": {
        "module": "statistics.ftl",
        "message": "statistics-true-retention-year",
        "reason": "Flutter's Year report period selects the same last-year range labeled Last year by Core statistics.ftl; the Flutter period selector supplies the time-window context.",
    },
    "statisticsTypeLearning": {
        "module": "statistics.ftl",
        "message": "statistics-counts-learning-cards",
        "reason": "Flutter's statistics type filter Learning uses the same card-state category labeled Learning by Core statistics.ftl.",
    },
    "statisticsTypeYoung": {
        "module": "statistics.ftl",
        "message": "statistics-counts-young-cards",
        "reason": "Flutter's statistics type filter Young uses the same card-state category labeled Young by Core statistics.ftl.",
    },
    "statisticsTypeMature": {
        "module": "statistics.ftl",
        "message": "statistics-counts-mature-cards",
        "reason": "Flutter's statistics type filter Mature uses the same card-state category labeled Mature by Core statistics.ftl.",
    },
    "statisticsTypeFiltered": {
        "module": "statistics.ftl",
        "message": "statistics-counts-filtered-cards",
        "reason": "Flutter's statistics type filter Filtered uses the same card-state category labeled Filtered by Core statistics.ftl.",
    },
    "statisticsHoursTotal": {
        "module": "statistics.ftl",
        "message": "statistics-total",
        "reason": "Flutter's hourly breakdown table uses Total as the aggregate column label, matching Core statistics.ftl's Total label for aggregate statistics.",
    },
    "statisticsRetentionPassed": {
        "module": "statistics.ftl",
        "message": "statistics-true-retention-pass",
        "reason": "Flutter's retention summary labels successful answers Passed; Core statistics.ftl labels the same successful retention outcome Pass.",
    },
    "statisticsRetentionFailed": {
        "module": "statistics.ftl",
        "message": "statistics-true-retention-fail",
        "reason": "Flutter's retention summary labels unsuccessful answers Failed; Core statistics.ftl labels the same unsuccessful retention outcome Fail.",
    },
    "statisticsSavePdf": {
        "module": "statistics.ftl",
        "message": "statistics-save-pdf",
        "reason": "Flutter's print-to-PDF action exports the current statistics report; Core statistics.ftl uses Save PDF for the same report export operation.",
    },
    "mediaCheckConfirmTrash": {
        "module": "media-check.ftl",
        "message": "media-check-delete-unused-confirm",
        "reason": "Flutter confirms moving unused media into trash; Core media-check.ftl's confirmation asks whether to delete unused media, whose implementation also moves files to trash.",
    },
    "statisticsDecks": {
        "module": "actions.ftl",
        "message": "actions-decks",
        "reason": "This is the Decks row heading in Flutter's statistics screen. Core actions-decks is the exact localized name of the same deck-list entity.",
    },
    "learningCards": {
        "module": "statistics.ftl",
        "message": "statistics-counts-learning-cards",
        "reason": "This labels the learning-card count in Flutter's statistics screen. Core statistics-counts-learning-cards is the same count category and exact English heading.",
    },
    "availableNewCards": {
        "module": "custom-study.ftl",
        "message": "custom-study-available-new-cards-2",
        "reason": "The Flutter limit dialog reports the available new-card count. Core's message is the same count-bearing value with a countString argument; the Flutter dialog now passes its computed count through that interpolation instead of assembling English text around the number.",
    },
    "availableReviewCards": {
        "module": "custom-study.ftl",
        "message": "custom-study-available-review-cards-2",
        "reason": "The Flutter limit dialog reports the available review-card count. Core's message is the same count-bearing value with a countString argument; the Flutter dialog now passes its computed count through that interpolation instead of assembling English text around the number.",
    },
    "inSubdecks": {
        "module": "custom-study.ftl",
        "message": "custom-study-available-child-count",
        "reason": "The Flutter limit dialog identifies the number of available cards in child decks. Core's available-child-count message has the same parenthetical wording and integer count argument; Flutter passes the child count as that argument.",
    },
    "reviewAheadDays": {
        "module": "custom-study.ftl",
        "message": "custom-study-review-ahead-by",
        "reason": "This labels the numeric field that selects how many days to review ahead. The Flutter copy states the unit before the operation, while Core's same-route field label states the operation before the number.",
    },
    "secondLimit": {
        "module": "decks.ftl",
        "message": "decks-limit-to",
        "reason": "This is the numeric card-count limit under Flutter's optional second filtered-deck filter. Core uses the same Limit to field label for both filter limits; the surrounding Filter 2 heading identifies the second control, so the same source message applies without inventing a second-only translation.",
    },
    "forgottenCardsDays": {
        "module": "custom-study.ftl",
        "message": "custom-study-review-cards-forgotten-in-last",
        "reason": "This labels the day-window field for reviewing forgotten cards. Core's custom-study field uses the same forgotten-card look-back period and leaves the numeric window to the adjacent input.",
    },
    "previewNewCardsDays": {
        "module": "custom-study.ftl",
        "message": "custom-study-preview-new-cards-added-in-the",
        "reason": "This labels the day-window field for previewing recently added new cards. Core's custom-study field uses the same added-card look-back period and leaves the numeric window to the adjacent input.",
    },
    "deckDeletionResult": {
        "module": "browsing.ftl",
        "message": "browsing-cards-deleted-with-deckname",
        "selectorPlural": True,
        "selectorVariable": "count",
        "argumentVariable": "cardsDeleted",
        "variables": {"deck_name": "deckName"},
        "reason": "Pinned AnkiDroid DeckPickerViewModel.kt's DeckDeletionResult.toHumanReadableString() directly calls TR.browsingCardsDeletedWithDeckname(count, deckName) for this result. The same Core message preserves the cardsDeleted plural selector and deckName argument, with the count shown before the deck name as Core does.",
    },
    "openDecks": {
        "module": "actions.ftl",
        "message": "actions-decks",
        "reason": "This Flutter navigation action opens the deck list. Core actions-decks is the localized route name for the same destination; Flutter adds the action verb for its button semantics.",
    },
    "newDeckName": {
        "module": "actions.ftl",
        "message": "actions-new-name",
        "reason": "This labels the replacement name entered while renaming a deck. Core actions-new-name is the same new-name field label, with a trailing colon in the source UI.",
    },
    "addCard": {
        "module": "actions.ftl",
        "message": "actions-add-note",
        "reason": "The Flutter deck-picker action opens the note editor to add a card. Core actions-add-note is the equivalent collection action; this app's shorter card wording refers to the resulting study card.",
    },
    "rebuildFilteredDeck": {
        "module": "actions.ftl",
        "message": "actions-rebuild",
        "reason": "This invokes the rebuild operation for the selected filtered deck. Core actions-rebuild is the same operation label; Flutter names the deck object explicitly.",
    },
    "deckAutoAdvanceBuryCard": {
        "module": "studying.ftl",
        "message": "studying-bury-card",
        "reason": "This auto-advance choice buries the current card. Core studying-bury-card is the same review action and has the exact English value.",
    },
    "orderRandom": {
        "module": "decks.ftl",
        "message": "decks-random",
        "reason": "This filtered-deck order option selects cards randomly. Core decks-random is the same random-order choice; the Flutter field adds the word order for context.",
    },
    "secondSearch": {
        "module": "decks.ftl",
        "message": "decks-filter-2",
        "reason": "This labels the second filtered-deck search expression. Core decks-filter-2 is the second filter control in the same filtered-deck editor.",
    },
    "rescheduleCards": {
        "module": "decks.ftl",
        "message": "decks-reschedule-cards-based-on-my-answers",
        "reason": "This setting controls whether the filtered deck reschedules cards based on answers. Core decks-reschedule-cards-based-on-my-answers is the same filtered-deck option; Flutter shortens the wording.",
    },
    "exportFormat": {
        "module": "exporting.ftl",
        "message": "exporting-export-format",
        "stripBoldLabelMarkup": True,
        "reason": "This labels the export format field. Core exporting-export-format is the same label; its HTML bold markup and terminal colon are presentation for the desktop heading, so the generator removes those two formatting details for Flutter's Material field label while preserving the locale-specific words.",
    },
    "deckDescriptionDiscardMessage": {
        "module": "card-templates.ftl",
        "message": "card-templates-discard-changes",
        "reason": "Pinned AnkiDroid EditDeckDescriptionDialog.kt invokes DiscardChangesDialog with its default TR.cardTemplatesDiscardChanges() message when the user leaves with edits. Core card-templates-discard-changes is that same warning.",
    },
    "deckPickerTitle": {
        "module": "actions.ftl",
        "message": "actions-decks",
        "reason": "The Flutter screen is the primary deck-list route. Core's actions-decks is the localized name of the same Decks route and has the exact English value.",
    },
    "search": {
        "module": "actions.ftl",
        "message": "actions-search",
        "reason": "This is the deck picker's generic search action. Core's actions-search has the same action label and exact English value.",
    },
    "closeSearch": {
        "module": "actions.ftl",
        "message": "actions-close",
        "reason": "This control exits the active search mode. Core's actions-close has the exact shared close-action label.",
    },
    "createDeck": {
        "module": "decks.ftl",
        "message": "decks-create-deck",
        "reason": "The deck picker action creates a new deck. Core decks.ftl's decks-create-deck is the same action label, differing only in capitalization.",
    },
    "cardsSelectedBy": {
        "module": "decks.ftl",
        "message": "decks-cards-selected-by",
        "reason": "This labels the filtered-deck search criteria selector. Core decks.ftl uses the same 'cards selected by' label for that control.",
    },
    "createEvenIfEmpty": {
        "module": "decks.ftl",
        "message": "decks_create_even_if_empty",
        "reason": "This option controls whether an empty filtered deck is still created. Core decks.ftl's create/update-even-if-empty option has the same condition and user decision.",
    },
    "renameDeck": {
        "module": "actions.ftl",
        "message": "actions-rename-deck",
        "reason": "This renames the selected deck. Core actions.ftl contains the exact same Rename Deck action.",
    },
    "deleteDeck": {
        "module": "decks.ftl",
        "message": "decks-delete-deck",
        "reason": "This deletes the selected deck. Core decks.ftl contains the same Delete Deck action label.",
    },
    "unbury": {
        "module": "actions.ftl",
        "message": "actions-unbury-unsuspend",
        "reason": "This deck-picker action returns buried cards to scheduling. Core actions.ftl's Unbury/Unsuspend action is the corresponding scheduler operation.",
    },
    "exportScope": {
        "module": "actions.ftl",
        "message": "actions-decks",
        "reason": "The export-scope selector labels its deck scope. Core actions-decks is the exact localized name for that same scope.",
    },
    "allDecks": {
        "module": "exporting.ftl",
        "message": "exporting-all-decks",
        "reason": "This export option selects every deck. Core exporting-all-decks has the same scope and label.",
    },
    "exportCollection": {
        "module": "exporting.ftl",
        "message": "exporting-anki-collection-package",
        "reason": "This export-format option emits an Anki collection package (.colpkg). Core exporting-anki-collection-package names the same package format; the Flutter label adds the filename extension for clarity.",
    },
    "exportApkg": {
        "module": "exporting.ftl",
        "message": "exporting-anki-deck-package",
        "reason": "This export-format option emits an Anki deck package (.apkg). Core exporting-anki-deck-package names the same package format; the Flutter label adds the filename extension for clarity.",
    },
    "exportNotes": {
        "module": "exporting.ftl",
        "message": "exporting-notes-in-plain-text",
        "reason": "This export-format option writes notes as plain text. Core exporting-notes-in-plain-text has the same format; Flutter adds the .txt extension.",
    },
    "exportCards": {
        "module": "exporting.ftl",
        "message": "exporting-cards-in-plain-text",
        "reason": "This export-format option writes cards as plain text. Core exporting-cards-in-plain-text has the same format; Flutter adds the .txt extension.",
    },
    "includeDeckConfigs": {
        "module": "exporting.ftl",
        "message": "exporting-include-deck-configs",
        "reason": "This Flutter export checkbox controls whether deck presets/configurations are included in the exported package. Core's exporting-include-deck-configs labels the same export option as deck presets.",
    },
    "includeLegacy": {
        "module": "exporting.ftl",
        "message": "exporting-support-older-anki-versions",
        "reason": "This Flutter export checkbox enables the legacy format for compatibility with older Anki versions. Core's exporting-support-older-anki-versions labels that same compatibility option.",
    },
    "includeDeckName": {
        "module": "exporting.ftl",
        "message": "exporting-include-deck",
        "reason": "This Flutter export checkbox controls whether each exported note includes its deck name. Core's exporting-include-deck labels the same exported field.",
    },
    "includeNotetypeName": {
        "module": "exporting.ftl",
        "message": "exporting-include-notetype",
        "reason": "This Flutter export checkbox controls whether each exported note includes its note type name. Core's exporting-include-notetype labels the same exported field.",
    },
    "includeGuid": {
        "module": "exporting.ftl",
        "message": "exporting-include-guid",
        "reason": "This Flutter export checkbox controls whether each exported note includes its GUID/unique identifier. Core's exporting-include-guid labels that same exported field as a unique identifier.",
    },
    "deckSecondsToShowQuestion": {
        "module": "deck-config.ftl",
        "message": "deck-config-seconds-to-show-question",
        "reason": "The Flutter auto-advance setting controls the seconds before showing the question action. Core's seconds-to-show-question label identifies the same setting; its trailing 'for' is grammatical context for the same field.",
    },
    "deckSecondsToShowAnswer": {
        "module": "deck-config.ftl",
        "message": "deck-config-seconds-to-show-answer",
        "reason": "The Flutter auto-advance setting controls the seconds before showing the answer action. Core's seconds-to-show-answer label identifies the same setting; its trailing 'for' is grammatical context for the same field.",
    },
    "deckAutoAdvanceShowReminder": {
        "module": "deck-config.ftl",
        "message": "deck-config-question-action-show-reminder",
        "reason": "This is the show-reminder choice in the auto-advance question-action selector. Core's question-action-show-reminder is the same selector choice.",
    },
    "deckOptionsBurySiblingsDescription": {
        "module": "deck-config.ftl",
        "message": "deck-config-bury-tooltip",
        "reason": "The Flutter sentence summarizes why sibling cards are hidden until the next day. Core's bury-tooltip is the authoritative explanatory text for the same sibling-burying controls; the source translation carries the complete explanation rather than the app's shortened summary.",
    },
    "cardTemplateSaved": {
        "module": "card-templates.ftl",
        "message": "card-templates-changes-saved",
        "reason": "The Flutter template editor success confirmation follows the save operation for template content. Core's card-templates-changes-saved is the same success state and is used by the Core template editor route.",
    },
    "cardTemplateDiscardTitle": {
        "module": "card-templates.ftl",
        "message": "card-templates-discard-changes",
        "reason": "The Flutter dialog title confirms leaving the template editor with unsaved changes. Core's card-templates-discard-changes is the same discard confirmation question for template edits.",
    },
    "discardChanges": {
        "module": "actions.ftl",
        "message": "actions-discard",
        "reason": "The Flutter confirmation dialog's destructive button discards its unsaved template edits. Core's actions-discard is the localized action used for that same choice.",
    },
    "cardTemplateQuestion": {
        "module": "card-templates.ftl",
        "message": "card-templates-front-template",
        "reason": "The Flutter template editor's Question tab edits the front of each card template; Core's Front Template label identifies that same editable side.",
    },
    "cardTemplateAnswer": {
        "module": "card-templates.ftl",
        "message": "card-templates-back-template",
        "reason": "The Flutter template editor's Answer tab edits the back of each card template; Core's Back Template label identifies that same editable side.",
    },
    "cardTemplateCss": {
        "module": "card-templates.ftl",
        "message": "card-templates-template-styling",
        "reason": "The Flutter template editor's CSS tab edits card template styling; Core's Template Styling label identifies that same editable content.",
    },
    "deckOptions": {
        "module": "deck-config.ftl",
        "message": "deck-config-title",
        "reason": "Deck Options heading for the same route. The Flutter key uses sentence case while Core uses title case.",
    },
    "deckOptionsNewDeckLimit": {
        "module": "scheduling.ftl",
        "message": "scheduling-new-cardsday",
        "reason": "The Flutter This Deck input sets the daily new-card cap for this deck. Core's New cards/day catalog label names the same numeric daily new-card limit field.",
    },
    "deckOptionsNewTodayLimit": {
        "module": "scheduling.ftl",
        "message": "scheduling-new-cardsday",
        "reason": "The Flutter Today Only input sets a temporary daily new-card cap for this deck. Core's New cards/day catalog label names the same numeric daily new-card limit field.",
    },
    "deckOptionsReviewDeckLimit": {
        "module": "scheduling.ftl",
        "message": "scheduling-maximum-reviewsday",
        "reason": "The Flutter This Deck input sets the daily review-card cap for this deck. Core's Maximum reviews/day catalog label names the same numeric daily review limit field.",
    },
    "deckOptionsReviewTodayLimit": {
        "module": "scheduling.ftl",
        "message": "scheduling-maximum-reviewsday",
        "reason": "The Flutter Today Only input sets a temporary daily review-card cap for this deck. Core's Maximum reviews/day catalog label names the same numeric daily review limit field.",
    },
    "deckOptionsFsrsManualEditWarning": {
        "module": "deck-config.ftl",
        "message": "deck-config-manual-parameter-edit-warning",
        "reason": "The Flutter warning appears when manual FSRS parameter editing is unlocked and explains the scheduling risk. Core's manual-parameter-edit warning advises that only the optimizer should modify those same parameters.",
    },
    "deckOptionsFsrsInvalidValues": {
        "module": "deck-config.ftl",
        "message": "deck-config-invalid-parameters",
        "reason": "This Flutter validation rejects malformed FSRS parameter values before applying them. Core's invalid-parameters message covers invalid values in the same FSRS parameter field; the app keeps its more specific message for wrong list lengths separately.",
    },
    "deckOptionsFsrsReviewCount": {
        "module": "statistics.ftl",
        "message": "statistics-reviews",
        "selectorPlural": True,
        "selectorVariable": "reviews",
        "argumentVariable": "reviews",
        "reason": "The Flutter progress and review-count labels format the number of review records with the same singular/plural wording. Core statistics.ftl's statistics-reviews is the exact counted review noun phrase and uses the same reviews selector argument.",
    },
    **{
        key: {
            "module": "deck-config.ftl",
            "message": "deck-config-revert-button-tooltip",
            "reason": f"This localized tooltip resets the {setting} field to its default value. Core's shared revert-button tooltip explicitly names the same reset-to-default action.",
        }
        for key, setting in {
            "deckOptionsLearningStepsRevert": "learning steps",
            "deckOptionsGraduatingIntervalRevert": "graduating interval",
            "deckOptionsBurySiblingsRevert": "sibling burial settings",
            "deckOptionsAudioRevert": "audio settings",
            "deckOptionsTimerRevert": "answer timer",
            "deckOptionsLapseSettingsRevert": "lapse settings",
            "deckOptionsAdvancedRevert": "advanced setting",
        }.items()
    },
    "deckOptionsNewLimit": {
        "module": "scheduling.ftl",
        "message": "scheduling-new-cardsday",
        "reason": "Label for the daily new-card limit; Core's slash-form label means the same cards-per-day limit.",
    },
    "deckOptionsReviewLimit": {
        "module": "scheduling.ftl",
        "message": "scheduling-maximum-reviewsday",
        "reason": "Label for the daily review-card limit; Core's maximum-reviews-per-day label names the same limit field.",
    },
    "deckOptionsGraduatingIntervalGood": {
        "module": "scheduling.ftl",
        "message": "scheduling-graduating-interval",
        "reason": "The Good response uses the graduating interval; Flutter adds the button name to disambiguate it from the Easy interval field.",
    },
    "deckOptionsGraduatingIntervalEasy": {
        "module": "scheduling.ftl",
        "message": "scheduling-easy-interval",
        "reason": "The Easy response uses the Easy interval; Flutter groups both interval fields under the graduating interval section.",
    },
    "deckOptionsGoodIntervalAboveEasy": {
        "module": "deck-config.ftl",
        "message": "deck-config-good-above-easy",
        "reason": "Both validate that the graduating (Good) interval does not exceed the Easy interval; Core states the equivalent constraint from the Easy interval's perspective.",
    },
    "deckOptionsLearningStepsAboveGraduating": {
        "module": "deck-config.ftl",
        "message": "deck-config-learning-step-above-graduating-interval",
        "reason": "Both validate that the graduating interval is not shorter than the final learning step; Flutter says longer than while Core says at least as long as.",
    },
    "deckOptionsLearningStepsDescription": {
        "module": "deck-config.ftl",
        "message": "deck-config-learning-steps-tooltip",
        "reason": "Both explain that learning steps are spaced waits for new cards and describe accepted delay units. Core provides more detail about Again/Good progression and default delays.",
    },
    "deckOptionsFsrsLegacyEvaluate": {
        "module": "deck-config.ftl",
        "message": "deck-config-evaluate-button",
        "reason": "Action button to evaluate FSRS parameters. Flutter adds the legacy scope to the generic Evaluate label used by the same Core action.",
    },
    "deckOptionsFsrsLegacyCancel": {
        "module": "actions.ftl",
        "message": "actions-cancel",
        "reason": "The button cancels the active legacy-parameter evaluation; Core's common Cancel action is the same control action.",
    },
    "deckOptionsFsrsComputeCurrent": {
        "module": "deck-config.ftl",
        "message": "deck-config-compute-optimal-weights",
        "reason": "This runs parameter computation for the selected preset. Core's Optimize FSRS parameters action invokes the corresponding computation workflow.",
    },
    "deckOptionsFsrsPresetProgress": {
        "module": "deck-config.ftl",
        "message": "deck-config-optimizing-preset",
        "variables": {"current_count": "current", "total_count": "total"},
        "reason": "Both show the current preset index and total during multi-preset FSRS processing. Core adds an optimizing verb and uses slash formatting; the arguments represent the same progress values.",
    },
    "deckOptionsHistoricalRetentionDescription": {
        "module": "deck-config.ftl",
        "message": "deck-config-historical-retention-tooltip",
        "reason": "Both explain why FSRS approximates missing review history, its 90% default assumption, and when to adjust historical retention. Core adds a final cautionary paragraph.",
    },
    "deckOptionsFsrsHealthCheck": {
        "module": "deck-config.ftl",
        "message": "deck-config-health-check",
        "reason": "The setting controls whether the FSRS health check runs with a current-preset parameter operation; Core's label names the same opt-in health check.",
    },
    "deckOptionsFsrsNoReviews": {
        "module": "deck-config.ftl",
        "message": "deck-config-fsrs-params-no-reviews",
        "reason": "Both report the absence of review data needed to compute FSRS parameters. The Flutter error shortens Core's explanation of deck assignment and retry steps.",
    },
    "deckOptionsFsrsGoodFit": {
        "module": "deck-config.ftl",
        "message": "deck-config-fsrs-good-fit",
        "reason": "Both are the positive result of the FSRS health check: Core says FSRS adapts well to the user's memory, while Flutter states that the check passed.",
    },
    "deckOptionsFsrsBadFit": {
        "module": "deck-config.ftl",
        "message": "deck-config-fsrs-bad-fit-warning",
        "reason": "Both are the negative result of the FSRS health check. Core supplies recommendations for the poor fit, while Flutter labels the same result succinctly.",
    },
    "deckOptionsFsrsLegacyNotEnoughData": {
        "module": "deck-config.ftl",
        "message": "deck-config-not-enough-history",
        "reason": "Both explain that the available review history is insufficient to evaluate the FSRS operation; Flutter makes the legacy-parameter scope explicit.",
    },
    "deckOptionsFsrsLegacyNoReviews": {
        "module": "deck-config.ftl",
        "message": "deck-config-fsrs-params-no-reviews",
        "reason": "Both report that no reviews are available for FSRS parameter evaluation; Flutter makes the legacy-evaluation scope explicit.",
    },
    "deckOptionsApplyAllParentLimits": {
        "module": "deck-config.ftl",
        "message": "deck-config-apply-all-parent-limits",
        "reason": "This control enables applying higher-level deck limits to selected subdecks; Core's shorter label names the same setting.",
    },
    "deckOptionsNewCardOrderTitle": {
        "module": "deck-config.ftl",
        "message": "deck-config-new-insertion-order",
        "reason": "Heading for the new-card insertion-order setting; Flutter makes the new-card scope explicit.",
    },
    "deckOptionsNewCardOrderRandom": {
        "module": "deck-config.ftl",
        "message": "deck-config-new-insertion-order-random",
        "reason": "Random insertion-order choice for new cards, matching Core's same option value.",
    },
    "deckOptionsBurySiblingsTitle": {
        "module": "deck-config.ftl",
        "message": "deck-config-bury-title",
        "reason": "Section heading for the bury-siblings controls; Core's shorter heading names the same section.",
    },
    "deckOptionsDisplayOrderTitle": {
        "module": "deck-config.ftl",
        "message": "deck-config-ordering-title",
        "reason": "Heading for card display-order settings. The source uses title case, while Flutter uses sentence case.",
    },
    "deckOptionsGatherDeck": {
        "module": "deck-config.ftl",
        "message": "deck-config-new-gather-priority-deck",
        "reason": "Deck choice in the new-card gather-priority selector, matching Core's same choice.",
    },
    "deckOptionsSortRandom": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-random",
        "reason": "Random choice in the new-card sort-order selector, matching Core's same choice.",
    },
    "deckOptionsReviewRandom": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-random",
        "reason": "Random choice in the review-order selector, matching Core's same choice.",
    },
    "deckOptionsFsrsPresetTab": {
        "module": "deck-config.ftl",
        "message": "deck-config-shared-preset",
        "reason": "Preset scope tab in the FSRS options section, matching Core's shared-preset tab label.",
    },
    "deckOptionsNewCardOrderRandomWarning": {
        "module": "deck-config.ftl",
        "message": "deck-config-new-insertion-order-random-with-v3",
        "reason": "Both warn that random insertion conflicts with the v3 scheduler and recommend sequential insertion. The Core wording additionally explains the separate gather-order setting.",
    },
    "deckOptionsBuryNewDescription": {
        "module": "scheduling.ftl",
        "message": "scheduling-bury-related-new-cards-until-the",
        "reason": "Describes hiding related new cards until the next day after a study action, matching Core's same bury behavior.",
    },
    "deckOptionsBuryReviewsDescription": {
        "module": "scheduling.ftl",
        "message": "scheduling-bury-related-reviews-until-the-next",
        "reason": "Describes hiding related review cards until the next day after a study action, matching Core's same bury behavior.",
    },
    "deckOptionsBuryInterdayLearningDescription": {
        "module": "deck-config.ftl",
        "message": "deck-config-bury-interday-learning-tooltip",
        "reason": "Describes burying related interday-learning cards until the next day; Core's tooltip describes the same condition.",
    },
    "deckOptionsLapsesTitle": {
        "module": "scheduling.ftl",
        "message": "scheduling-lapses2",
        "reason": "Heading for the lapse settings section; Core's lower-case form is used as a section label.",
    },
    "deckOptionsLearningStepsTooLargeForFsrs": {
        "module": "deck-config.ftl",
        "message": "deck-config-steps-too-large-for-fsrs",
        "reason": "Same warning that learning steps of at least one day are not recommended with FSRS enabled.",
    },
    "deckOptionsFsrsRescheduleWarning": {
        "module": "deck-config.ftl",
        "message": "deck-config-reschedule-cards-warning",
        "reason": "Both warn that rescheduling adds review entries and can make many cards due, and should be used sparingly.",
    },
    "deckOptionsFsrsOptimizeAll": {
        "module": "deck-config.ftl",
        "message": "deck-config-save-and-optimize",
        "reason": "Action optimizes the FSRS parameters across all presets; Core's label is the corresponding all-presets optimization action.",
    },
    "deckOptionsFsrsSaveAndOptimizeAll": {
        "module": "deck-config.ftl",
        "message": "deck-config-save-and-optimize",
        "reason": "Same all-presets Save and Optimize action, with the Flutter label shortened for the button.",
    },
    "deckOptionsFsrsParamsOptimal": {
        "module": "deck-config.ftl",
        "message": "deck-config-fsrs-params-optimal",
        "reason": "Both report that the current FSRS parameters need no further optimization.",
    },
    "deckOptionsFsrsUndoLabel": {
        "module": "deck-config.ftl",
        "message": "deck-config-compute-optimal-weights",
        "reason": "Undo history names the completed operation, optimizing FSRS parameters; this is the Core label for that operation.",
    },
    "deckOptionsAdvancedTitle": {
        "module": "deck-config.ftl",
        "message": "deck-config-advanced-title",
        "reason": "Heading for the same advanced deck-option section; Core adds the word Settings.",
    },
    "filteredDeckOrderOldestReviewedFirst": {
        "module": "decks.ftl",
        "message": "decks-oldest-seen-first",
        "reason": "Filtered-deck card order by oldest last-review date; Core's same filtered-deck option says oldest seen first.",
    },
    "filteredDeckOrderRandom": {
        "module": "decks.ftl",
        "message": "decks-random",
        "reason": "Random filtered-deck card order, matching Core's random-order option in the filtered-deck options catalog.",
    },
    "filteredDeckOrderIntervalsAscending": {
        "module": "decks.ftl",
        "message": "decks-increasing-intervals",
        "reason": "Filtered-deck cards are ordered by increasing review interval, matching Core's same order option.",
    },
    "filteredDeckOrderIntervalsDescending": {
        "module": "decks.ftl",
        "message": "decks-decreasing-intervals",
        "reason": "Filtered-deck cards are ordered by decreasing review interval, matching Core's same order option.",
    },
    "filteredDeckOrderLapses": {
        "module": "decks.ftl",
        "message": "decks-most-lapses",
        "reason": "Filtered-deck cards are ordered by lapse count; Core's option selects cards with most lapses first.",
    },
    "filteredDeckOrderAdded": {
        "module": "decks.ftl",
        "message": "decks-order-added",
        "reason": "Filtered-deck cards are ordered by the date added, matching Core's ascending added-date option.",
    },
    "filteredDeckOrderReverseAdded": {
        "module": "decks.ftl",
        "message": "decks-latest-added-first",
        "reason": "Filtered-deck cards are ordered by latest-added first, matching Core's descending added-date option.",
    },
    "filteredDeckOrderRetrievabilityAscending": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-retrievability-ascending",
        "reason": "Core's rslib/src/decks/filtered.rs uses this deck-config message for the same ascending retrievability order in filtered-deck options.",
    },
    "filteredDeckOrderRetrievabilityDescending": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-retrievability-descending",
        "reason": "Core's rslib/src/decks/filtered.rs uses this deck-config message for the same descending retrievability order in filtered-deck options.",
    },
    "customStudy": {
        "module": "actions.ftl",
        "message": "actions-custom-study",
        "reason": "This Deck Picker action opens the Custom Study flow; Core's `actions-custom-study` is the corresponding action label.",
    },
    "customStudyAllCardsRandom": {
        "module": "custom-study.ftl",
        "message": "custom-study-all-cards-in-random-order-dont",
        "reason": "This Custom Study choice asks Core to gather all cards in random order without rescheduling them, matching the option named explicitly in Core's Custom Study catalog.",
    },
    "databaseCheckProgressTitle": {
        "module": "database-check.ftl",
        "message": "database-check-title",
        "reason": "AnkiDroid's DatabaseCheck.kt delegates this operation to Core fixIntegrity(); Core's Check Database title names the same route.",
    },
    "databaseCheckStageIntegrity": {
        "module": "database-check.ftl",
        "message": "database-check-checking-integrity",
        "reason": "AnkiDroid's DatabaseCheck.kt displays the Core database-check progress stage; this message is the integrity-check stage label.",
    },
    "databaseCheckStageCards": {
        "module": "database-check.ftl",
        "message": "database-check-checking-cards",
        "reason": "AnkiDroid's DatabaseCheck.kt displays the Core database-check progress stage; this message is the card-check stage label.",
    },
    "databaseCheckStageNotes": {
        "module": "database-check.ftl",
        "message": "database-check-checking-notes",
        "reason": "AnkiDroid's DatabaseCheck.kt displays the Core database-check progress stage; this message is the note-check stage label.",
    },
    "databaseCheckStageHistory": {
        "module": "database-check.ftl",
        "message": "database-check-checking-history",
        "reason": "AnkiDroid's DatabaseCheck.kt displays the Core database-check progress stage; this message is the review-history stage label.",
    },
    "databaseCheckRebuilt": {
        "module": "database-check.ftl",
        "message": "database-check-rebuilt",
        "reason": "AnkiDroid's DatabaseCheck.kt shows TR.databaseCheckRebuilt() when Core fixIntegrity() succeeds, matching Flutter's success result.",
    },
    "databaseCheckCorrupt": {
        "module": "database-check.ftl",
        "message": "database-check-corrupt",
        "reason": "Both report that the active collection file/database is corrupt; Core's database-check result additionally recommends restoring a backup.",
    },
    "databaseCheckCardPropertiesFixed": {
        "module": "database-check.ftl",
        "message": "database-check-card-properties",
        "reason": "AnkiDroid DatabaseCheck.kt displays Core fixIntegrity() results; both count card properties repaired because their values are invalid.",
    },
    "databaseCheckLastReviewTimeFixed": {
        "module": "database-check.ftl",
        "message": "database-check-card-last-review-time-empty",
        "reason": "AnkiDroid DatabaseCheck.kt displays Core fixIntegrity() results; both count cards whose missing last-review time is restored.",
    },
    "databaseCheckCardsWithoutTemplateRemoved": {
        "module": "database-check.ftl",
        "message": "database-check-missing-templates",
        "reason": "AnkiDroid DatabaseCheck.kt displays Core fixIntegrity() results; both count cards removed because their note type has no matching template.",
    },
    "databaseCheckNoteFieldCountsFixed": {
        "module": "database-check.ftl",
        "message": "database-check-field-count",
        "reason": "AnkiDroid DatabaseCheck.kt displays Core fixIntegrity() results; both count notes whose stored field count is repaired.",
    },
    "databaseCheckOrphanCardsRemoved": {
        "module": "database-check.ftl",
        "message": "database-check-card-missing-note",
        "reason": "AnkiDroid DatabaseCheck.kt displays Core fixIntegrity() results; both count cards removed because their note is missing.",
    },
    "databaseCheckDecksRecovered": {
        "module": "database-check.ftl",
        "message": "database-check-missing-decks",
        "reason": "AnkiDroid DatabaseCheck.kt displays Core fixIntegrity() results; both count missing decks recovered during repair.",
    },
    "databaseCheckDuplicateCardsRemoved": {
        "module": "database-check.ftl",
        "message": "database-check-duplicate-card-ords",
        "reason": "AnkiDroid DatabaseCheck.kt displays Core fixIntegrity() results; both count cards removed because their templates have duplicate ordinals.",
    },
    "databaseCheckRevlogFixed": {
        "module": "database-check.ftl",
        "message": "database-check-revlog-properties",
        "reason": "AnkiDroid DatabaseCheck.kt displays Core fixIntegrity() results; both count review log entries repaired for invalid properties.",
    },
    "databaseCheckInvalidUtf8Fixed": {
        "module": "database-check.ftl",
        "message": "database-check-notes-with-invalid-utf8",
        "reason": "AnkiDroid DatabaseCheck.kt displays Core fixIntegrity() results; both count notes repaired to remove invalid UTF-8.",
    },
    "databaseCheckInvalidIdsFixed": {
        "module": "database-check.ftl",
        "message": "database-check-fixed-invalid-ids",
        "selectorPlural": True,
        "selectorVariable": "count",
        "argumentVariable": "count",
        "reason": "The Flutter database check repairs note, card, and review-log IDs above the one-day timestamp cutoff in _fixInvalidIds(); Core's database-check-fixed-invalid-ids selector reports the same future-timestamp objects repaired, with the same counted result.",
    },
    "deckOptionsEasyDaysNoNormalWarning": {
        "module": "deck-config.ftl",
        "message": "deck-config-easy-days-no-normal-days",
        "reason": "Both warn that Easy Days must include at least one Normal day. The Core message's simple term reference resolves to the localized Normal option label.",
    },
    "deckOptionsEasyDaysRescheduleWarning": {
        "module": "deck-config.ftl",
        "message": "deck-config-easy-days-change",
        "reason": "Both warn that changing Easy Days does not affect existing review schedules unless FSRS rescheduling is enabled. Core's simple message references resolve to the localized rescheduling option label.",
    },
    "deckOptionsFsrsProgressReviews": {
        "module": "deck-config.ftl",
        "message": "deck-config-percent-of-reviews",
        "variables": {"pct": "percent"},
        "reason": "FSRS optimization progress reports a percentage of reviewed cards; Core's plural message has the same percentage and review-count arguments.",
    },
    "deckOptionsEasyDayMonday": {
        "module": "deck-config.ftl",
        "message": "deck-config-easy-days-monday",
        "reason": "Weekday choice in the same Easy Days control; Core uses the short weekday form to fit the option row.",
    },
    "deckOptionsEasyDayTuesday": {
        "module": "deck-config.ftl",
        "message": "deck-config-easy-days-tuesday",
        "reason": "Weekday choice in the same Easy Days control; Core uses the short weekday form to fit the option row.",
    },
    "deckOptionsEasyDayWednesday": {
        "module": "deck-config.ftl",
        "message": "deck-config-easy-days-wednesday",
        "reason": "Weekday choice in the same Easy Days control; Core uses the short weekday form to fit the option row.",
    },
    "deckOptionsEasyDayThursday": {
        "module": "deck-config.ftl",
        "message": "deck-config-easy-days-thursday",
        "reason": "Weekday choice in the same Easy Days control; Core uses the short weekday form to fit the option row.",
    },
    "deckOptionsEasyDayFriday": {
        "module": "deck-config.ftl",
        "message": "deck-config-easy-days-friday",
        "reason": "Weekday choice in the same Easy Days control; Core uses the short weekday form to fit the option row.",
    },
    "deckOptionsEasyDaySaturday": {
        "module": "deck-config.ftl",
        "message": "deck-config-easy-days-saturday",
        "reason": "Weekday choice in the same Easy Days control; Core uses the short weekday form to fit the option row.",
    },
    "deckOptionsEasyDaySunday": {
        "module": "deck-config.ftl",
        "message": "deck-config-easy-days-sunday",
        "reason": "Weekday choice in the same Easy Days control; Core uses the short weekday form to fit the option row.",
    },
    "fsrsReviewOrderIntervalsAscending": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-ascending-intervals",
        "reason": "Both select shorter review intervals first; Core labels the same ascending interval order directly.",
    },
    "fsrsReviewOrderIntervalsDescending": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-descending-intervals",
        "reason": "Both select longer review intervals first; Core labels the same descending interval order directly.",
    },
    "fsrsReviewOrderEaseAscending": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-ascending-ease",
        "reason": "Both select lower ease values first; Core labels the same ascending ease order directly.",
    },
    "fsrsReviewOrderEaseDescending": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-descending-ease",
        "reason": "Both select higher ease values first; Core labels the same descending ease order directly.",
    },
    "fsrsReviewOrderRetrievabilityAscending": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-retrievability-ascending",
        "reason": "Both select lower retrievability first; Core labels the same ascending retrievability order directly.",
    },
    "fsrsReviewOrderRetrievabilityDescending": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-retrievability-descending",
        "reason": "Both select higher retrievability first; Core labels the same descending retrievability order directly.",
    },
    "fsrsReviewOrderRandom": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-random",
        "reason": "Both name the random review-order choice used by the simulator.",
    },
    "browserFilterDecks": {
        "module": "browsing.ftl",
        "message": "browsing-sidebar-decks",
        "reason": "The Deck filter's label is the same Core Browser sidebar filter heading; AnkiDroid's browser uses Core browsing translations for this filter surface.",
    },
    "browserAllDecks": {
        "module": "browsing.ftl",
        "message": "browsing-whole-collection",
        "reason": "This browser scope includes cards from every deck; Core's Whole Collection label names the equivalent scope in browser search.",
    },
    "browserDueFiltered": {
        "module": "browsing.ftl",
        "message": "browsing-filtered",
        "reason": "Both mark a card as belonging to a filtered deck; Core displays the same state as '(filtered)'.",
    },
    "browserLearning": {
        "module": "browsing.ftl",
        "message": "browsing-learning",
        "reason": "Both label cards in the learning state in the browser; Core's state annotation adds parentheses for inline display.",
    },
    "browserPreviewMark": {
        "module": "browsing.ftl",
        "message": "browsing-toggle-mark",
        "reason": "The preview action toggles the card's mark state, matching Core's Toggle Mark browser action.",
    },
    "browserPreviewFlag": {
        "module": "browsing.ftl",
        "message": "browsing-flag",
        "reason": "This opens the card flag picker. Core's Flag label names the corresponding browser card-flag control.",
    },
    "browserMode": {
        "module": "browsing.ftl",
        "message": "browsing-toggle-showing-cards-notes",
        "reason": "The tooltip opens the Cards/Notes mode selector. Core's Toggle Cards/Notes label names the same Browser mode control.",
    },
    "browserEdit": {
        "module": "studying.ftl",
        "message": "studying-edit",
        "reason": "This opens the editor for selected Browser cards/notes; Core uses the same Edit action label for opening a note editor while studying.",
    },
    "browserDueNew": {
        "module": "statistics.ftl",
        "message": "statistics-due-for-new-card",
        "variables": {"number": "count"},
        "reason": "The Browser's New due value is the new card's position number. Core's New #{number} message describes that same scheduler due value; Flutter omits the hash symbol.",
    },
    "browserCollectionOperationUndo": {
        "module": "undo.ftl",
        "message": "undo-undo-action",
        "variables": {"val": "action"},
        "reason": "The snackbar action undoes the named Core collection operation. Core's Undo {val} message is the same action and uses the matching operation-label argument.",
    },
    "browserTimespanSeconds": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-seconds",
        "selectorPlural": True,
        "variables": {"count": "amount"},
        "reason": "This formats non-singular elapsed seconds in the Browser. Core's duration plural includes each locale's grammatical categories and the same amount argument.",
    },
    "browserTimespanSecond": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-seconds",
        "selectorQuantity": "one",
        "reason": "This formats exactly one elapsed second. The pinned Core duration selector supplies the localized one form; the amount is fixed to one as in the Flutter key.",
    },
    "browserTimespanMinutes": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-minutes",
        "selectorPlural": True,
        "variables": {"count": "amount"},
        "reason": "This formats non-singular elapsed minutes in the Browser. Core's duration plural includes each locale's grammatical categories and the same amount argument.",
    },
    "browserTimespanMinute": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-minutes",
        "selectorQuantity": "one",
        "reason": "This formats exactly one elapsed minute. The pinned Core duration selector supplies the localized one form; the amount is fixed to one as in the Flutter key.",
    },
    "browserTimespanHours": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-hours",
        "selectorPlural": True,
        "variables": {"count": "amount"},
        "reason": "This formats non-singular elapsed hours in the Browser. Core's duration plural includes each locale's grammatical categories and the same amount argument.",
    },
    "browserTimespanHour": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-hours",
        "selectorQuantity": "one",
        "reason": "This formats exactly one elapsed hour. The pinned Core duration selector supplies the localized one form; the amount is fixed to one as in the Flutter key.",
    },
    "browserTimespanDays": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-days",
        "selectorPlural": True,
        "variables": {"count": "amount"},
        "reason": "This formats non-singular elapsed days in the Browser. Core's duration plural includes each locale's grammatical categories and the same amount argument.",
    },
    "browserTimespanDay": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-days",
        "selectorQuantity": "one",
        "reason": "This formats exactly one elapsed day. The pinned Core duration selector supplies the localized one form; the amount is fixed to one as in the Flutter key.",
    },
    "browserTimespanMonths": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-months",
        "selectorPlural": True,
        "variables": {"count": "amount"},
        "reason": "This formats non-singular elapsed months in the Browser. Core's duration plural includes each locale's grammatical categories and the same amount argument.",
    },
    "browserTimespanMonth": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-months",
        "selectorQuantity": "one",
        "reason": "This formats exactly one elapsed month. The pinned Core duration selector supplies the localized one form; the amount is fixed to one as in the Flutter key.",
    },
    "browserTimespanYears": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-years",
        "selectorPlural": True,
        "variables": {"count": "amount"},
        "reason": "This formats non-singular elapsed years in the Browser. Core's duration plural includes each locale's grammatical categories and the same amount argument.",
    },
    "browserTimespanYear": {
        "module": "scheduling.ftl",
        "message": "scheduling-time-span-years",
        "selectorQuantity": "one",
        "reason": "This formats exactly one elapsed year. The pinned Core duration selector supplies the localized one form; the amount is fixed to one as in the Flutter key.",
    },
    "browserPreviewFlagNone": {
        "module": "browsing.ftl",
        "message": "browsing-no-flag",
        "reason": "The flag picker uses Core's No Flag option when clearing a card's flag.",
    },
    "browserFilterNoteTypes": {
        "module": "browsing.ftl",
        "message": "browsing-sidebar-notetypes",
        "reason": "The Note Types filter uses the same localized Core Browser filter heading.",
    },
    "browserFilterCardStates": {
        "module": "browsing.ftl",
        "message": "browsing-sidebar-card-state",
        "reason": "The Card States filter uses Core's Card State filter heading for the same browser state selector.",
    },
    "browserFilterFlagNone": {
        "module": "browsing.ftl",
        "message": "browsing-no-flag",
        "reason": "This filter selects cards with no flag, matching Core's No Flag option in the browser filter.",
    },
    "browserFilterCardStateLearning": {
        "module": "statistics.ftl",
        "message": "statistics-counts-learning-cards",
        "reason": "AnkiDroid's CardState.Learning label calls this Core statistics message; Flutter uses the same label for the corresponding browser state filter.",
    },
    "browserFilterCardStateReview": {
        "module": "browsing.ftl",
        "message": "browsing-sidebar-card-state-review",
        "reason": "AnkiDroid's CardState.Review label calls this Core browsing message; Flutter uses the same label for the corresponding browser state filter.",
    },
    "browserFilterCardStateBuried": {
        "module": "statistics.ftl",
        "message": "statistics-counts-buried-cards",
        "reason": "AnkiDroid's CardState.Buried label calls this Core statistics message; Flutter uses the same label for the corresponding browser state filter.",
    },
    "browserFilterCardStateSuspended": {
        "module": "browsing.ftl",
        "message": "browsing-suspended",
        "reason": "AnkiDroid's CardState.Suspended label calls this Core browsing message; Flutter uses the same label for the corresponding browser state filter.",
    },
    "browserColumnSortField": {
        "module": "browsing.ftl",
        "message": "browsing-sort-field",
        "reason": "The column-sort dialog uses Core's Sort Field label for the same browser sort criterion.",
    },
    "browserColumnDeck": {
        "module": "decks.ftl",
        "message": "decks-deck",
        "reason": "Core's rslib/src/browser_table.rs labels the BrowserColumns Deck column with TR.decksDeck; AnkiDroid uses this Core column label in its browser.",
    },
    "browserColumnCardType": {
        "module": "card-stats.ftl",
        "message": "card-stats-card-template",
        "reason": "The browser Card type column displays the card's template/type, the same field Core labels Card Type in card stats.",
    },
    "browserColumnCardModified": {
        "module": "search.ftl",
        "message": "search-card-modified",
        "reason": "Core's rslib/src/browser_table.rs labels the BrowserColumns CardMod column with TR.searchCardModified; AnkiDroid uses this Core column label in its browser.",
    },
    "browserColumnNoteModified": {
        "module": "search.ftl",
        "message": "search-note-modified",
        "reason": "Core's rslib/src/browser_table.rs labels the BrowserColumns NoteMod column with TR.searchNoteModified; AnkiDroid uses this Core column label in its browser.",
    },
    "browserColumnNoteType": {
        "module": "card-stats.ftl",
        "message": "card-stats-note-type",
        "reason": "The browser Note type column displays the note type, matching Core's card-stats field label.",
    },
    "browserColumnEase": {
        "module": "browsing.ftl",
        "message": "browsing-ease",
        "reason": "The browser column displays the card's ease value, matching Core's browser Ease column label.",
    },
    "browserColumnInterval": {
        "module": "browsing.ftl",
        "message": "browsing-interval",
        "reason": "The browser column displays a card's review interval, matching Core's browser Interval column label.",
    },
    "browserColumnLapses": {
        "module": "scheduling.ftl",
        "message": "scheduling-lapses",
        "reason": "Core's rslib/src/browser_table.rs labels the BrowserColumns Lapses column with TR.schedulingLapses; AnkiDroid uses this Core column label in its browser.",
    },
    "browserColumnFsrsDifficulty": {
        "module": "card-stats.ftl",
        "message": "card-stats-fsrs-difficulty",
        "reason": "Both name the FSRS difficulty field for a card; Core defines this exact card-stats metric label.",
    },
    "browserColumnFsrsRetrievability": {
        "module": "card-stats.ftl",
        "message": "card-stats-fsrs-retrievability",
        "reason": "Both name the FSRS retrievability field for a card; Core defines this exact card-stats metric label.",
    },
    "browserColumnFsrsStability": {
        "module": "card-stats.ftl",
        "message": "card-stats-fsrs-stability",
        "reason": "Both name the FSRS stability field for a card; Core defines this exact card-stats metric label.",
    },
    "browserColumnOriginalPosition": {
        "module": "card-stats.ftl",
        "message": "card-stats-new-card-position",
        "reason": "Both label the stored new-card position shown in the browser column and Core card statistics.",
    },
    "fsrsSimulatorTitle": {
        "module": "deck-config.ftl",
        "message": "deck-config-fsrs-simulator-experimental",
        "reason": "Title for the FSRS simulator route. Core marks the same simulator experimental; Flutter's title omits that qualifier.",
    },
    "fsrsSimulatorOpen": {
        "module": "deck-config.ftl",
        "message": "deck-config-fsrs-simulate-desired-retention-experimental",
        "reason": "Action opens the FSRS desired-retention simulator represented by this Core message.",
    },
    "fsrsSimulatorDays": {
        "module": "deck-config.ftl",
        "message": "deck-config-days-to-simulate",
        "reason": "Input controls the number of days simulated, matching the Core simulator field.",
    },
    "fsrsSimulatorExtraCards": {
        "module": "deck-config.ftl",
        "message": "deck-config-additional-new-cards-to-simulate",
        "reason": "Input controls the number of additional new cards included in the simulation.",
    },
    "fsrsSimulatorDesiredRetention": {
        "module": "deck-config.ftl",
        "message": "deck-config-desired-retention",
        "reason": "Desired-retention percentage field in the FSRS simulator; Flutter includes the unit in the label.",
    },
    "fsrsSimulatorEasyDays": {
        "module": "deck-config.ftl",
        "message": "deck-config-easy-days-title",
        "reason": "Names the Easy Days simulator controls; Core uses the same title for its Easy Days setting.",
    },
    "fsrsSimulatorAdvanced": {
        "module": "deck-config.ftl",
        "message": "deck-config-advanced-settings",
        "reason": "Expands the same advanced simulator settings section.",
    },
    "fsrsSimulatorMaxInterval": {
        "module": "scheduling.ftl",
        "message": "scheduling-maximum-interval",
        "reason": "Maximum review interval field in the simulator; Flutter adds the unit in the label.",
    },
    "fsrsSimulatorClearLast": {
        "module": "deck-config.ftl",
        "message": "deck-config-clear-last-simulate",
        "reason": "Clears the previous simulator run, matching Core's clear-last-simulation action.",
    },
    "fsrsSimulatorRun": {
        "module": "deck-config.ftl",
        "message": "deck-config-simulate",
        "reason": "Runs the FSRS simulation; Core uses this exact action label for its simulator.",
    },
    "fsrsSimulatorSmooth": {
        "module": "deck-config.ftl",
        "message": "deck-config-smooth-graph",
        "reason": "Toggles graph smoothing for the simulator chart, matching Core's simulator graph control.",
    },
    "fsrsSimulatorSuspendLeeches": {
        "module": "deck-config.ftl",
        "message": "deck-config-suspend-leeches",
        "reason": "Toggles leech suspension in the simulator, matching Core's same deck-option label.",
    },
    "fsrsSimulatorEfficiency": {
        "module": "deck-config.ftl",
        "message": "deck-config-fsrs-simulator-radio-efficiency",
        "reason": "Names the FSRS simulator's efficiency chart metric; Core defines the same simulator metric label.",
    },
    "fsrsSimulatorMemorized": {
        "module": "deck-config.ftl",
        "message": "deck-config-fsrs-simulator-radio-memorized",
        "reason": "Names the simulator chart's accumulated memorized-card measure, the same measure Core calls Memorized.",
    },
    "fsrsSimulatorReviewOrder": {
        "module": "deck-config.ftl",
        "message": "deck-config-review-sort-order",
        "reason": "Selects the review sorting order used by the simulator; Flutter shortens Core's Review sort order label.",
    },
    "fsrsSimulatorTime": {
        "module": "deck-config.ftl",
        "message": "deck-config-fsrs-simulator-y-axis-title-time",
        "reason": "Simulator time-cost chart metric represented by Core's Review Time/Day label.",
    },
    "fsrsSimulatorOptimalRetention": {
        "module": "deck-config.ftl",
        "message": "deck-config-compute-optimal-retention",
        "reason": "Runs Core's computation of the minimum recommended retention; the Flutter UI names this the optimal-retention calculation.",
    },
    "fsrsSimulatorComputeOptimalRetention": {
        "module": "deck-config.ftl",
        "message": "deck-config-compute-optimal-retention",
        "reason": "Button computes the recommended retention value using the same Core optimal-retention operation.",
    },
    "fsrsSimulatorRetentionBelowRecommendation": {
        "module": "deck-config.ftl",
        "message": "deck-config-desired-retention-below-optimal",
        "reason": "Both report that the current desired retention is below the recommended optimum and recommend increasing it.",
    },
    "fsrsSimulatorRetentionFailed": {
        "module": "deck-config.ftl",
        "message": "deck-config-unable-to-determine-desired-retention",
        "reason": "Both report failure to compute the minimum recommended retention for the selected simulation.",
    },
    "fsrsSimulatorRetentionAxis": {
        "module": "statistics.ftl",
        "message": "statistics-true-retention-title",
        "reason": "Chart axis names the predicted retention measure, matching Core's retention metric label.",
    },
    "fsrsSimulatorRecommendedRetention": {
        "module": "deck-config.ftl",
        "message": "deck-config-predicted-minimum-recommended-retention",
        "variables": {"num": "retention"},
        "reason": "Reports the computed minimum recommended retention with the same percentage value; Core's $num placeholder corresponds to Flutter's retention argument.",
    },
    "fsrsSimulatorRetentionIterations": {
        "module": "deck-config.ftl",
        "message": "deck-config-iterations",
        "reason": "Progress counter for the simulator's retention recommendation computation; Core uses the same iteration counter with singular wording and an ellipsis.",
    },
    "fsrsReviewOrderDay": {
        "module": "deck-config.ftl",
        "message": "deck-config-sort-order-due-date-then-random",
        "reason": "Simulator's Due date choice sorts review candidates by due date; Core's due-date sort uses the same primary order with random tie-breaking.",
    },
    "cardInfoDeck": {
        "module": "card-stats.ftl",
        "message": "card-stats-deck-name",
        "reason": "The Flutter Deck row displays the card's deck name, the same card-info field labeled Deck in Core's card-stats route.",
    },
    "cardInfoInterval": {
        "module": "card-stats.ftl",
        "message": "card-stats-interval",
        "reason": "The Flutter card-info row displays the card's review interval; Core uses this label for that same card-stats field. Flutter adds 'value' to distinguish it from the raw interval metadata row.",
    },
    "cardInfoLapses": {
        "module": "card-stats.ftl",
        "message": "card-stats-lapse-count",
        "reason": "Both label the card's lapse count in the card-info statistics table; Core's message is the exact plural label used for the same field.",
    },
    "noteEditorDeck": {
        "module": "decks.ftl",
        "message": "decks-deck",
        "reason": "The Flutter note editor's deck selector is labeled with Core's Deck field label.",
    },
    "noteEditorNoteType": {
        "module": "notetypes.ftl",
        "message": "notetypes-notetype",
        "reason": "The Flutter note editor's note-type selector uses Core's Note Type label for the same selector.",
    },
    "noteEditorChooseDeck": {
        "module": "browsing.ftl",
        "message": "browsing-select-deck",
        "reason": "Both are the action label for choosing a deck in a deck-selection surface.",
    },
    "noteEditorFirstFieldEmpty": {
        "module": "adding.ftl",
        "message": "adding-the-first-field-is-empty",
        "reason": "AnkiDroid's NoteFieldsCheckResult calls TR.addingTheFirstFieldIsEmpty for this validation; Flutter uses the same validation in the note editor.",
    },
    "noteEditorImageOcclusionEmpty": {
        "module": "notetypes.ftl",
        "message": "notetypes-no-occlusion-created2",
        "reason": "AnkiDroid's NoteFieldsCheckResult calls TR.notetypesNoOcclusionCreated2 for this image-occlusion validation; Flutter uses the same validation.",
    },
    "noteEditorFieldNotCloze": {
        "module": "adding.ftl",
        "message": "adding-cloze-outside-cloze-field",
        "reason": "AnkiDroid's NoteFieldsCheckResult calls TR.addingClozeOutsideClozeField for this validation; Flutter uses the same cloze-field restriction.",
    },
}

BROWSER_DURATION_SINGULAR_KEYS = {
    f"browserTimespan{unit}"
    for unit in ("Second", "Minute", "Hour", "Day", "Month", "Year")
}
BROWSER_DURATION_PLURAL_KEYS = {
    f"browserTimespan{unit}s"
    for unit in ("Second", "Minute", "Hour", "Day", "Month", "Year")
}


def normalize_browser_duration_value(key: str, value: str) -> str:
    """Keep Browser duration ARBs' placeholder and ICU APIs consistent."""
    if key in BROWSER_DURATION_SINGULAR_KEYS:
        return re.sub(r"^1(?=\s)", "{amount}", value)
    if key in BROWSER_DURATION_PLURAL_KEYS:
        if re.search(r"\{\s*amount\s*,\s*plural\s*,", value):
            nested = re.fullmatch(
                r"\{amount, plural, other\{(\{amount, plural, .*\})\}\}",
                value,
            )
            if nested:
                value = nested.group(1)
            return value
        scalar = re.sub(r"\{\s*amount\s*\}", "{count}", value)
        return f"{{amount, plural, other{{{scalar}}}}}"
    return value
MANUAL_MAPPINGS = {
    "preferencesGeneral": {
        "file": "10-preferences.xml",
        "resource": "pref_cat_general",
        "allowEnglishDifference": True,
        "reason": "This is the General section heading in Flutter's Global Preferences screen. The pinned AnkiDroid preference catalog marks pref_cat_general as the General preference category, the same section role.",
    },
    "preferencesBrowserFontSize": {
        "file": "10-preferences.xml",
        "resource": "card_browser_font_size",
        "allowEnglishDifference": True,
        "reason": "This labels the card-browser text scaling setting in Flutter's Global Preferences screen. The pinned AnkiDroid card_browser_font_size setting is the corresponding card-browser font scaling control.",
    },
    "preferencesShowBrowserMediaFilenames": {
        "file": "10-preferences.xml",
        "resource": "card_browser_hide_media",
        "allowEnglishDifference": True,
        "reason": "This labels whether media filenames appear in card-browser fields. The pinned AnkiDroid card_browser_hide_media resource presents the same user-facing display-filenames setting despite its legacy identifier.",
    },
    "preferencesGesturesSummary": {
        "file": "10-preferences.xml",
        "resource": "gestures_summ",
        "allowEnglishDifference": True,
        "reason": "This describes the configured touch gestures used to operate the Reviewer. Pinned AnkiDroid gestures_summ describes assigning gestures to answering and editing cards, the same gesture-control setting.",
    },
    "preferencesReviewer": {
        "file": "10-preferences.xml",
        "resource": "pref_cat_reviewer",
        "allowEnglishDifference": True,
        "reason": "This is the Study screen section heading in Flutter's Global Preferences screen. Pinned AnkiDroid pref_cat_reviewer is the same study-screen preference category.",
    },
    "preferencesHideHardAndEasy": {
        "file": "10-preferences.xml",
        "resource": "hide_hard_and_easy",
        "allowEnglishDifference": True,
        "reason": "This labels the preference that hides the Hard and Easy answer buttons. Pinned AnkiDroid hide_hard_and_easy is the same setting; Flutter spells the two button labels without typographic quotes.",
    },
    "preferencesCenterVertically": {
        "file": "10-preferences.xml",
        "resource": "vertical_centering",
        "allowEnglishDifference": True,
        "reason": "This labels vertical card-content centering. Pinned AnkiDroid vertical_centering is the corresponding card content alignment setting.",
    },
    "preferencesAnswerButtonPosition": {
        "file": "10-preferences.xml",
        "resource": "answer_buttons_position",
        "allowEnglishDifference": True,
        "reason": "This labels the preference for answer-button placement. Pinned AnkiDroid answer_buttons_position is the same position setting.",
    },
    "preferencesPositionBottom": {
        "file": "10-preferences.xml",
        "resource": "answer_buttons_position_labels_1",
        "allowEnglishDifference": True,
        "reason": "This is the Bottom choice for Flutter's answer-button placement setting. It maps to the second value of pinned AnkiDroid's answer_buttons_position_labels string-array, which is the corresponding study-screen answer-button position control.",
    },
    "preferencesPositionTop": {
        "file": "10-preferences.xml",
        "resource": "answer_buttons_position_labels_0",
        "allowEnglishDifference": True,
        "reason": "This is the Top choice for Flutter's answer-button placement setting. It maps to the first value of pinned AnkiDroid's answer_buttons_position_labels string-array, the matching study-screen answer-button position control; the explicit map resolves ambiguity with an unrelated toolbar-position string.",
    },
    "preferencesPositionHidden": {
        "file": "10-preferences.xml",
        "resource": "answer_buttons_position_labels_2",
        "allowEnglishDifference": True,
        "reason": "This is the Hidden choice for Flutter's answer-button placement setting. It maps to the third value of pinned AnkiDroid's answer_buttons_position_labels string-array, whose source label is None for the same no-button placement.",
    },
    "preferencesCornerGestures": {
        "file": "10-preferences.xml",
        "resource": "gestures_corner_touch",
        "allowEnglishDifference": True,
        "reason": "This labels nine-point touch gestures. Pinned AnkiDroid gestures_corner_touch is the same gesture mode, with its English value written as 9-point touch.",
    },
    "preferencesCornerGesturesSummary": {
        "file": "10-preferences.xml",
        "resource": "gestures_corner_touch_summary",
        "allowEnglishDifference": True,
        "reason": "This describes enabling touch gestures at card corners and center. Pinned AnkiDroid gestures_corner_touch_summary describes allowing touch gestures in screen corners for the same nine-point gesture mode.",
    },
    "addSharedDeck": {
        "file": "04-network.xml",
        "resource": "menu_get_shared_decks",
        "allowEnglishDifference": True,
        "reason": "Flutter's Deck Picker opens SharedDecksScreen, an in-app WebView for browsing and importing AnkiWeb shared decks. Pinned AnkiDroid SharedDecksActivity serves the same AnkiWeb shared-deck browsing/import route, and 04-network.xml#menu_get_shared_decks labels the corresponding entry action; Flutter uses the add-focused wording for its route title.",
    },
    "editDeckDescription": {
        "file": "01-core.xml",
        "resource": "edit_deck_description",
        "allowEnglishDifference": True,
        "reason": "Pinned AnkiDroid DeckPickerContextMenu.kt uses edit_deck_description for the same deck-description editor action; the resource comment identifies it as editing the deck description, while Flutter spells out the object in its label.",
    },
    "addDeckReminder": {
        "file": "10-preferences.xml",
        "resource": "add_reminder",
        "allowEnglishDifference": True,
        "reason": "Pinned AnkiDroid 10-preferences.xml comments identify add_reminder as the add button in its review reminder screen. Flutter's deck-specific label adds the selected scope to the same add-reminder action.",
    },
    "addAllDecksReminder": {
        "file": "10-preferences.xml",
        "resource": "add_reminder",
        "allowEnglishDifference": True,
        "reason": "Pinned AnkiDroid 10-preferences.xml comments identify add_reminder as the add button in its review reminder screen. Flutter's all-decks label adds the selected scope to the same add-reminder action.",
    },
    "setupAnki": {
        "file": "02-strings.xml",
        "resource": "intro_get_started",
        "allowEnglishDifference": True,
        "reason": "The Flutter StartupShell button starts first-run onboarding. Pinned AnkiDroid 02-strings.xml marks intro_get_started as the action to start the app for the first time, making it the equivalent onboarding CTA.",
    },
    "collectionOpenFailed": {
        "file": "09-backup.xml",
        "resource": "open_collection_failed_title",
        "allowEnglishDifference": True,
        "reason": "The Flutter StartupShell uses this title when opening the configured collection fails. Pinned AnkiDroid DatabaseErrorDialog.kt uses open_collection_failed_title for its collection-load failure dialog; the wording differs slightly but denotes the same failed-open state.",
    },
    "deckNameExists": {
        "file": "02-strings.xml",
        "resource": "error_name_exists",
        "allowEnglishDifference": True,
        "reason": "AnkiDroid's pinned CreateDeckDialog uses error_name_exists when the entered deck name is already present; this Flutter message is the same duplicate-name validation with the object made explicit.",
    },
    "deckDescriptionSaved": {
        "file": "02-strings.xml",
        "resource": "deck_description_saved",
        "allowEnglishDifference": True,
        "reason": "AnkiDroid's deck-description edit flow uses deck_description_saved for its successful save snackbar; this Flutter message reports the same successful deck-description update.",
    },
    "profileNameTooLongError": {
        "file": "03-dialogs.xml",
        "resource": "profile_name_too_long_error",
        "placeholderOrder": ["limit"],
        "reason": "The source validation message and Flutter validation message have the same wording and one integer placeholder; Android %1$d maps to Flutter {limit}.",
    },
    "browserPreviewProgress": {
        "file": "02-strings.xml",
        "resource": "preview_progress_bar_text",
        "placeholderOrder": ["current", "total"],
        "reason": "The previewer progress label has the same wording and two integer placeholders; Android %1$d/%2$d map to Flutter {current}/{total}.",
    },
    "cardBrowserTitle": {
        "file": "12-dont-translate.xml",
        "resource": "bottom_nav_browse",
        "reason": "AnkiDroid BottomNavController uses bottom_nav_browse for the Browse route label. The source file is marked in progress and has no localized variants, so keep the English fallback.",
    },
    "browserSearchHint": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_search_hint",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment identifies this as the Card Browser search-field hint; the Flutter copy adds the object being searched.",
    },
    "browserSavedSearches": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_list_my_searches",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment block identifies this as the Card Browser saved-search list; the Flutter copy spells out that the listed searches are saved.",
    },
    "browserSavedSearchName": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_list_my_searches_new_name",
        "allowEnglishDifference": True,
        "reason": "The pinned source string asks for the name of the current saved search; the Flutter field uses the shorter label Search name.",
    },
    "browserSavedSearchDuplicate": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_list_my_searches_new_search_error_dup",
        "allowEnglishDifference": True,
        "reason": "The pinned source string is the duplicate saved-search-name error; the Flutter copy expands the same duplicate-name condition.",
    },
    "browserHistoryShowMore": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_see_more",
        "allowEnglishDifference": True,
        "reason": "The pinned source Card Browser search-history section names its expand action See more; Flutter uses the equivalent Show more wording.",
    },
    "browserHistoryShowLess": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_see_less",
        "allowEnglishDifference": True,
        "reason": "The pinned source Card Browser search-history section names its collapse action See less; Flutter uses the equivalent Show less wording.",
    },
    "browserColumnOptions": {
        "file": "07-cardbrowser.xml",
        "resource": "browse_manage_columns",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment identifies this Card Browser action as opening column management; the Flutter dialog labels the same control Column options.",
    },
    "browserRemoveColumn": {
        "file": "07-cardbrowser.xml",
        "resource": "exclude_column",
        "allowEnglishDifference": True,
        "reason": "The pinned source column-management action excludes a column from the active list; the Flutter action removes it from that list.",
    },
    "browserSortActiveSection": {
        "file": "07-cardbrowser.xml",
        "resource": "user_active_columns",
        "allowEnglishDifference": True,
        "reason": "The pinned source column-management resource names the active column group; Flutter uses it as the heading for currently active sortable columns.",
    },
    "browserSortOtherSection": {
        "file": "07-cardbrowser.xml",
        "resource": "user_potential_columns",
        "allowEnglishDifference": True,
        "reason": "The pinned source column-management resource names columns available to add; Flutter uses it for the remaining sortable columns group.",
    },
    "browserSortCardsOnly": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_order_subtitle_cards_mode_only",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment explicitly says this message is shown when sorting FSRS columns in Notes mode; Flutter's shorter text keeps the same Cards-mode restriction.",
    },
    "browserSortTextAscending": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_order_subtitle_text_ascending",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment defines this as the ascending text-column sort direction (A before Z); Flutter spells the same direction as A to Z.",
    },
    "browserSortTextDescending": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_order_subtitle_text_descending",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment defines this as the descending text-column sort direction (Z before A); Flutter spells the same direction as Z to A.",
    },
    "browserSort": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_change_display_order_title",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment identifies this as the Card Browser sort-dialog title; Flutter uses Sort cards for the same display-order chooser.",
    },
    "browserSortUseField": {
        "file": "07-cardbrowser.xml",
        "resource": "card_browser_order_subtitle_use_sort_field",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment says this message is the fix shown when Question/Answer content cannot be sorted. Flutter shows its concise Use Sort Field action in that same unavailable-sort case.",
    },
    "browserPreviewNext": {
        "file": "02-strings.xml",
        "resource": "previewer_next",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment identifies this as the next-button label in the card previewer; Flutter uses the same action with an explicit card noun.",
    },
    "browserPreviewPrevious": {
        "file": "02-strings.xml",
        "resource": "previewer_back",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment identifies this as the back-button label in the card previewer; the paired previewer controls navigate to the previous card, as Flutter labels this action.",
    },
    "browserPreviewBackSideOnly": {
        "file": "10-preferences.xml",
        "resource": "toggle_backside_only",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment identifies this as the control that toggles backside-only mode in the preview screen; Flutter exposes the same mode as Show answers only.",
    },
    "day": {
        "file": "03-dialogs.xml",
        "resource": "set_due_date_label_suffix",
        "sourceType": "plural",
        "quantity": "one",
        "reason": "The pinned source plural comment says this is the suffix on a numeric day input; it matches the Flutter singular day suffix.",
    },
    "days": {
        "file": "03-dialogs.xml",
        "resource": "set_due_date_label_suffix",
        "sourceType": "plural",
        "quantity": "other",
        "reason": "The pinned source plural comment says this is the suffix on a numeric day input; it matches the Flutter plural day suffix.",
    },
    "collectionBack": {
        "file": "18-standard-models.xml",
        "resource": "back_field_name",
        "reason": "The pinned source comment identifies back_field_name as the name of the back field of a card; Flutter's collection callback uses this same stock field label.",
    },
    "options": {
        "file": "02-strings.xml",
        "resource": "study_options",
        "reason": "The pinned source comment identifies study_options as the Options heading for Filtered Deck (Custom Study) options, matching the Flutter filtered-deck options section heading.",
    },
    "deckOptionsFsrsHealthCheckRetry": {
        "file": "04-network.xml",
        "resource": "retry",
        "reason": "The Core source has no Retry label. The shared AnkiDroid retry action is used to retry saving this setting after a failed save.",
    },
    "editReminder": {
        "file": "10-preferences.xml",
        "resource": "edit_review_reminder",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment identifies this as the title for editing an existing review reminder; Flutter uses the shorter title Edit reminder for the same route.",
    },
    "reviewRemindersTitle": {
        "file": "12-dont-translate.xml",
        "resource": "review_reminders_do_not_translate",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment identifies this resource as the notification-channel name for the Review Reminders feature. It is intentionally untranslated in AnkiDroid; this Flutter title uses the same feature name in sentence case.",
    },
    "reviewReminderChannelName": {
        "file": "12-dont-translate.xml",
        "resource": "review_reminders_do_not_translate",
        "allowEnglishDifference": True,
        "reason": "The pinned source comment identifies this resource as the notification-channel name for the same Review Reminders feature. It is intentionally untranslated in AnkiDroid.",
    },
}
APP_OWNED_EVIDENCE = {
    "preferencesLoading": (
        "Transient loading semantics label in apps/anki/lib/global_preferences_screen.dart. "
        "The pinned AnkiDroid catalogs have no equivalent preferences-screen loading state."
    ),
    "preferencesLoadFailed": (
        "Error state in apps/anki/lib/global_preferences_screen.dart that includes the "
        "Flutter preference-load exception for retry. Pinned AnkiDroid has no equivalent "
        "localized Preferences route load-error sentence."
    ),
    "preferencesSaveFailed": (
        "Error feedback in apps/anki/lib/global_preferences_screen.dart that includes the "
        "Flutter preference-save exception. Pinned AnkiDroid has no equivalent setting-save "
        "failure sentence in its preference catalogs."
    ),
    "preferencesThemeSystem": (
        "Choice in Flutter's app theme selector in apps/anki/lib/global_preferences_screen.dart. "
        "Pinned AnkiDroid has no system-theme option label because its application theme "
        "selection is implemented differently."
    ),
    "preferencesShowAudioPlayButtons": (
        "Flutter Global Preferences switch for the app's show-audio-replay-control behavior. "
        "The pinned AnkiDroid preference catalogs do not contain this setting."
    ),
    "preferencesShowAudioPlayButtonsSummary": (
        "Flutter Global Preferences explanation for when the audio-replay control appears. "
        "The pinned AnkiDroid preference catalogs do not contain this app-specific setting."
    ),
    "preferencesShowTopbar": (
        "Boolean show/hide control for Flutter's Reviewer toolbar in "
        "apps/anki/lib/global_preferences_screen.dart. Pinned AnkiDroid exposes toolbar "
        "position options rather than this Flutter visibility toggle."
    ),
    "homeTitle": (
        "Flutter startup-shell application title in apps/anki/lib/startup_shell.dart. "
        "The pinned AnkiDroid source ships the AnkiDroid product name in its application "
        "manifest/resources; the short Anki title is this Flutter application's brand "
        "and has no equivalent AnkiDroid string."
    ),
    "activeProfile": (
        "Profile status line in apps/anki/lib/startup_shell.dart, interpolating the "
        "currently active Flutter profile name. The pinned SwitchProfilesScreen.kt "
        "renders profile rows without a corresponding active-profile status sentence, "
        "so the name-bearing status has no source catalog equivalent."
    ),
    "editProfile": (
        "Name-specific screen-reader tooltip in apps/anki/lib/startup_shell.dart. "
        "Pinned Android 02-strings.xml#edit_profile labels the generic edit icon only; "
        "it has no profile-name placeholder or locale-safe ordering for the added name, "
        "so this contextual Flutter accessibility label is app-owned."
    ),
    "clearSearch": (
        "Deck Picker search-field clear button in apps/anki/lib/deck_picker_screen.dart. "
        "The pinned Android/Core catalogs have search and close actions but no clear-text "
        "field action; this control clears the current query without leaving search mode."
    ),
    "refreshDecks": (
        "Reload action on apps/anki/lib/statistics_screen.dart. The pinned Android/Core "
        "statistics routes do not expose a deck-list reload control or matching action; "
        "this retries the Flutter screen's asynchronous deck query."
    ),
    "loadingDecks": (
        "Loading state label in apps/anki/lib/statistics_screen.dart while Flutter's "
        "FutureBuilder waits for the local deck query. The pinned Android screen uses "
        "collection initialization and has no equivalent deck-list loading status."
    ),
    "decksUnavailable": (
        "Service-disconnected empty state in apps/anki/lib/deck_picker_screen.dart. "
        "The pinned Android application owns a local CollectionManager and has no "
        "optional collection-service connection state, so this Flutter integration "
        "message has no Android/Core equivalent."
    ),
    "deckLoadFailed": (
        "Generic Flutter deck-query failure status shown in statistics_screen.dart and "
        "deck_picker_screen.dart. Pinned AnkiDroid routes surface specific collection "
        "open/database errors rather than this shared asynchronous service failure."
    ),
    "noDecks": (
        "Flutter Deck Picker empty-collection state in deck_picker_screen.dart. "
        "Pinned Android 01-core.xml#empty_deck describes a selected deck containing no "
        "cards, not a collection with no decks, and therefore is not the same state."
    ),
    "noDeckMatches": (
        "Flutter Deck Picker query-result state in deck_picker_screen.dart when its "
        "local search filters every deck out. Pinned Android 02-strings.xml#search_decks "
        "labels the search control but has no no-results message for this Flutter list."
    ),
    "studyDeck": (
        "Name-bearing screen-reader label for each deck's study button in "
        "deck_picker_screen.dart. Core decks.ftl#decks-study-deck is the generic "
        "two-word action with no deck-name argument, so it cannot provide this "
        "per-row accessible name without inventing locale-specific concatenation."
    ),
    "deckCounts": (
        "Flutter Deck Picker's single accessible summary for new, learning, and due "
        "counts in deck_picker_screen.dart. Pinned Android 03-dialogs.xml provides "
        "separate count descriptions and Core statistics.ftl provides separate "
        "category labels, but neither source has this combined three-value message."
    ),
    "deckActions": (
        "Name-bearing screen-reader label for the per-deck overflow menu in "
        "deck_picker_screen.dart. Pinned Android exposes generic menu actions and "
        "Core actions.ftl has no menu label with a deck-name argument; Flutter adds "
        "the row identity for repeated controls."
    ),
    "deckName": (
        "Reusable Flutter text-field label in deck_picker_screen.dart for create, "
        "rename, and filtered-deck forms. Core decks.ftl#decks-new-deck-name is only "
        "the new-deck prompt and Android has no generic deck-name field label for "
        "all three contexts."
    ),
    "deckActionFailed": (
        "Shared Flutter snackbar for caught deck-operation errors in "
        "deck_picker_screen.dart. Pinned AnkiDroid reports operation-specific errors "
        "and Core undo.ftl has no generic operation-failed message; this common "
        "repository exception state is Flutter-owned."
    ),
    "secondLimit": (
        "Label for the card limit input under the optional second filtered-deck filter "
        "in deck_picker_screen.dart. Core decks.ftl labels the second search as Filter 2 "
        "and uses one generic Limit to label for either limit, but has no distinct "
        "second-limit label required by this Flutter form."
    ),
    "delayAgain": (
        "Seconds-valued filtered-deck preview delay field in deck_picker_screen.dart. "
        "Core decks.ftl#decks-delay-for-button is for a review-button delay without a "
        "seconds unit, while Core's scheduling delay settings use interval expressions; "
        "neither describes this Flutter preview-seconds value."
    ),
    "delayHard": (
        "Seconds-valued filtered-deck preview delay field in deck_picker_screen.dart. "
        "Core decks.ftl#decks-delay-for-button is for a review-button delay without a "
        "seconds unit, while Core's scheduling delay settings use interval expressions; "
        "neither describes this Flutter preview-seconds value."
    ),
    "delayGood": (
        "Seconds-valued filtered-deck preview delay field in deck_picker_screen.dart. "
        "Core decks.ftl#decks-delay-for-button is for a review-button delay without a "
        "seconds unit, while Core's scheduling delay settings use interval expressions; "
        "neither describes this Flutter preview-seconds value."
    ),
    "emptyFilteredDeck": (
        "Action label in the filtered-deck overflow menu in deck_picker_screen.dart. "
        "Pinned Android 01-core.xml#empty_filtered_deck is a progress message ('Emptying…'), "
        "and Core actions.ftl#actions-empty-cards targets selected browser cards rather "
        "than clearing a filtered deck; neither is the same menu action label."
    ),
    "exportUnsupported": (
        "Flutter export capability guard in deck_picker_screen.dart when a selected "
        "format is not implemented by this platform adapter. Pinned AnkiDroid and Core "
        "support their own export formats and contain no equivalent unsupported-format "
        "state for the Flutter adapter."
    ),
    "scheduleReminders": (
        "Deck-scoped review-reminder action in deck_picker_screen.dart. Pinned Android "
        "10-preferences.xml#add_reminder belongs to the global reminder preference screen "
        "and does not schedule per-deck notifications; this Flutter action's scope and "
        "behavior have no source equivalent."
    ),
    "expandDeck": (
        "Name-specific accessibility label for expanding a deck row in "
        "deck_picker_screen.dart. Pinned Android 01-core.xml#expand supplies only a "
        "generic label and has no deck-name argument; Flutter's contextual label is "
        "needed to distinguish repeated tree controls."
    ),
    "collapseDeck": (
        "Name-specific accessibility label for collapsing a deck row in "
        "deck_picker_screen.dart. Pinned Android 01-core.xml#collapse supplies only a "
        "generic label and has no deck-name argument; Flutter's contextual label is "
        "needed to distinguish repeated tree controls."
    ),
    "reviewerTypeAnswerUnavailable": (
        "Flutter typed-answer fallback status in reviewer_screen.dart when a controller "
        "does not implement comparison or the source deck lacks a comparison backend. "
        "Pinned AnkiDroid ReviewerViewModel always delegates to Core TypeAnswer and has "
        "no unavailable-service state."
    ),
    "reviewerTypeAnswerFailed": (
        "Flutter typed-answer comparison exception status in reviewer_screen.dart. "
        "Pinned AnkiDroid PreviewerViewModel and ReviewerViewModel call Core TypeAnswer "
        "without this Flutter adapter's recoverable comparison-failure branch."
    ),
    "customStudyCardsToStudy": (
        "Numeric card-count field label in Flutter's selective custom-study form in "
        "deck_picker_screen.dart. Core custom-study.ftl#custom-study-select is a verb "
        "used with a count in its desktop sentence, not a standalone editable field label."
    ),
    "customStudyIncludeTag": (
        "Per-tag include-checkbox semantic label in deck_picker_screen.dart, with the "
        "tag name interpolated to distinguish repeated choices. Core custom-study.ftl "
        "has a section instruction but no per-tag action or tag-name placeholder."
    ),
    "customStudyExcludeTag": (
        "Per-tag exclude-checkbox semantic label in deck_picker_screen.dart, with the "
        "tag name interpolated to distinguish repeated choices. Core custom-study.ftl "
        "has a section instruction but no per-tag action or tag-name placeholder."
    ),
    "customStudyTooManyTags": (
        "Flutter selective-study validation in deck_picker_screen.dart enforcing its "
        "100-tag input cap. Pinned Core custom-study.ftl has no tag-count limit or "
        "matching validation state."
    ),
    "customStudyPositiveCount": (
        "Flutter selective-study numeric-field validation in deck_picker_screen.dart "
        "rejecting zero and negative card counts. Pinned Core custom-study.ftl has no "
        "matching standalone validation message for this Flutter form."
    ),
    "customStudyInclude": (
        "Header for Flutter's include-tag checkbox column in deck_picker_screen.dart. "
        "Core custom-study.ftl's require-tags sentence is an instruction above its own "
        "tag selector, not a translated label for this table column."
    ),
    "customStudyExclude": (
        "Header for Flutter's exclude-tag checkbox column in deck_picker_screen.dart. "
        "Core custom-study.ftl's select-tags-to-exclude sentence is an instruction above "
        "its own selector, not a translated label for this table column."
    ),
    "reviewAheadMinimumDays": (
        "Flutter custom-study input validator in deck_picker_screen.dart requires at "
        "least one day. Core custom-study.ftl's review-ahead field has no minimum-day "
        "validation message because the source form does not enforce this Flutter rule."
    ),
    "deckDeletionUndone": (
        "Flutter-owned transaction-specific completion snackbar in "
        "apps/anki/lib/deck_picker_screen.dart after its deck-deletion undo callback. "
        "Pinned Core undo.ftl only has the generic action-undone pattern requiring "
        "an action label; no static deck-deletion message or matching Android resource exists."
    ),
    "deckDeletionRedone": (
        "Flutter-owned transaction-specific completion snackbar in "
        "apps/anki/lib/deck_picker_screen.dart after its deck-deletion redo callback. "
        "Pinned Core undo.ftl only has the generic action-redone pattern requiring "
        "an action label; no static deck-deletion message or matching Android resource exists."
    ),
    "deckDeletionFlushWarning": (
        "Flutter-owned warning in apps/anki/lib/deck_picker_screen.dart when the "
        "deck deletion was applied but its local storage flush failed. The pinned "
        "AnkiDroid DeckPickerViewModel deletion result and Core browsing.ftl have no "
        "post-operation flush-failure state or equivalent localized message."
    ),
    "unburyingDeck": (
        "Flutter-owned progress label in apps/anki/lib/deck_picker_screen.dart while "
        "its deck-scoped unbury request is running. Pinned Android DeckPickerViewModel.kt "
        "runs unburyDeck through undoableOp without a progress message, and Core studying.ftl "
        "has no deck-unbury progress label."
    ),
    "deckUnburiedResult": (
        "Flutter-owned deck-scoped completion snackbar in apps/anki/lib/deck_picker_screen.dart, "
        "including both cardsUnburied and deckName. Pinned Android 02-strings.xml's "
        "unbury_cards_feedback plural reports only a card count (and is used by the Browser), "
        "so it cannot identify the deck for this Deck Picker operation."
    ),
    "deckUnburyUndone": (
        "Flutter-owned transaction-specific completion snackbar in "
        "apps/anki/lib/deck_picker_screen.dart after its deck-unbury undo callback. "
        "Pinned Core undo.ftl offers only a generic action-undone pattern with a required "
        "action argument, not this static deck-scoped feedback."
    ),
    "deckUnburyRedone": (
        "Flutter-owned transaction-specific completion snackbar in "
        "apps/anki/lib/deck_picker_screen.dart after its deck-unbury redo callback. "
        "Pinned Core undo.ftl offers only a generic action-redone pattern with a required "
        "action argument, not this static deck-scoped feedback."
    ),
    "deckDescriptionSaveFailed": (
        "Flutter-owned save-exception status in apps/anki/lib/deck_description_editor.dart. "
        "The pinned Android EditDeckDescriptionDialogViewModel.kt does not catch or "
        "display save errors; it only emits Saved after its collection update completes, "
        "and the Android deck-description catalog contains a success snackbar but no "
        "equivalent failure message."
    ),
    "invalidReminderNotification": (
        "Flutter-owned invalid notification-tap validation in "
        "apps/anki/lib/startup_shell.dart and the review-reminder tap handler. "
        "Pinned AnkiDroid 03-dialogs.xml has reminder scheduling warnings but no "
        "invalid tapped-notification identifier state."
    ),
    "editReminderAtTime": (
        "Flutter-owned per-row accessibility action in "
        "apps/anki/lib/review_reminders_screen.dart. The time argument distinguishes "
        "which reminder a screen reader will edit; pinned Android only has the "
        "generic edit_review_reminder screen title and no time-bearing action label."
    ),
    "deleteReminderAtTime": (
        "Flutter-owned per-row accessibility action in "
        "apps/anki/lib/review_reminders_screen.dart. The time argument identifies "
        "the specific reminder to delete; pinned Android's reminder catalogs have "
        "no corresponding delete control or time placeholder."
    ),
    "enableReminderAtTime": (
        "Flutter-owned state-dependent row action in "
        "apps/anki/lib/review_reminders_screen.dart, naming the reminder time and "
        "whether its notification is being enabled. Pinned Android reminder strings "
        "have a disable action only and no time-bearing enable counterpart."
    ),
    "minimumDueCards": (
        "Flutter-owned input label for a per-reminder due-count threshold in "
        "apps/anki/lib/review_reminders_screen.dart. Pinned Android "
        "notification_minimum_cards_due is a preference sentence ('More than N cards due'), "
        "not the editable minimum threshold label for an individual reminder."
    ),
    "retryNotificationPermission": (
        "Flutter-owned retry button after requesting platform notification access "
        "in apps/anki/lib/review_reminders_screen.dart. Pinned Android's "
        "reminder catalogs describe notification preferences and scheduling errors "
        "but have no retry-permission action."
    ),
    "allDecksScope": (
        "Flutter-owned scope label for reminders that cover the entire collection "
        "in apps/anki/lib/review_reminders_screen.dart. Pinned Android reminder "
        "resources have no all-decks reminder scope choice; Core exporting-all-decks "
        "is an export option and not this reminder scope."
    ),
    "deckReminderScope": (
        "Flutter-owned reminder-row summary in apps/anki/lib/review_reminders_screen.dart "
        "that includes both the selected deck identifier and its due-card count. "
        "Pinned Android reminder resources do not expose per-deck reminder row "
        "summaries or these interpolated values."
    ),
    "retryNotificationPermissionFailed": (
        "Flutter-owned status message in apps/anki/lib/review_reminders_screen.dart "
        "that reports a platform permission-request exception. Pinned Android "
        "03-dialogs.xml reminder messages cover scheduling capacity and have no "
        "permission-request exception argument."
    ),
    "welcomeTitle": (
        "Flutter-owned welcome heading in apps/anki/lib/startup_shell.dart for "
        "the app's profile-and-storage onboarding route. Pinned AnkiDroid "
        "InitialActivity and 02-strings.xml provide an intro_get_started action "
        "but no Welcome-to-Anki heading or equivalent title."
    ),
    "welcomeBody": (
        "Flutter-owned onboarding explanation in apps/anki/lib/startup_shell.dart "
        "that combines storage setup, first profile creation, and beginning use. "
        "Pinned AnkiDroid InitialActivity and the 02-strings.xml/03-dialogs.xml "
        "catalogs have no matching body; their initial flow offers different "
        "storage permission and sync choices."
    ),
    "storageSetupFailed": (
        "Flutter-owned generic failure for StartupPort.completeOnboarding in "
        "apps/anki/lib/startup_shell.dart. Pinned AnkiDroid's ankidroid_init_failed_storage "
        "is a narrower Android storage-access failure and requires raw error details; "
        "it does not describe failure to configure this Flutter storage provider."
    ),
    "startupCheckFailed": (
        "Flutter-owned catch-all failure for StartupPort.isFirstRun in "
        "apps/anki/lib/startup_shell.dart, which checks this app's onboarding state. "
        "Pinned AnkiDroid InitialActivity performs its own startup/setup checks but "
        "the Android catalogs contain no equivalent first-run-status query failure message."
    ),
    "cardTemplateDiscardBody": (
        "Flutter-owned explanatory body in apps/anki/lib/card_template_editor_screen.dart "
        "for its unsaved-draft confirmation. Pinned Core card-templates.ftl supplies "
        "the confirmation question and Discard action but no separate sentence "
        "explaining that edits have not been saved."
    ),
    "cardTemplateSaveUnavailable": (
        "Flutter-owned capability explanation in apps/anki/lib/card_template_editor_screen.dart "
        "for the SQLite editor's supported subset. The pinned Android CardTemplateEditor "
        "delegates to Core's card-template route, whose card-templates.ftl has no "
        "message about this app's SQLite-only restrictions."
    ),
    "cardTemplateTargetChangedMessage": (
        "Flutter-owned asynchronous draft-protection message in "
        "apps/anki/lib/card_template_editor_screen.dart when the selected note type "
        "changes during editing. The pinned Core card-template route and "
        "card-templates.ftl have no equivalent target-change guard or preserved-draft state."
    ),
    "profileLoadFailed": (
        "Flutter-owned load error from apps/anki/lib/startup_shell.dart when the "
        "profile route cannot query its Flutter ProfileManager adapter. The pinned "
        "AnkiDroid SwitchProfilesViewModel.kt still marks profile loading as TODO, "
        "and its 02-strings.xml/03-dialogs.xml catalogs have no load-failure state."
    ),
    "profileOperationFailed": (
        "Flutter-owned save/rename failure shown by apps/anki/lib/startup_shell.dart "
        "when ProfileManager create or rename operations throw. The pinned Android "
        "SwitchProfilesViewModel.kt has create/rename TODOs and its profile resource "
        "entries only cover names and input validation, not persistence failures."
    ),
    "profileSwitchFailed": (
        "Flutter-owned switch-operation failure shown by apps/anki/lib/startup_shell.dart "
        "when the Flutter profile service rejects switching. The pinned Android "
        "SwitchProfilesViewModel.kt has no implemented switch operation or failure "
        "catalog message; 02-strings.xml only labels the profile screen/actions."
    ),
    "profileSwitchBlocked": (
        "Flutter-owned presentation of ProfileSwitchGuardBlocked in "
        "apps/anki/lib/startup_shell.dart. Although pinned Android "
        "ProfileSwitchGuard.kt defines backup, media-sync, and collection-busy "
        "reasons, its 02-strings.xml and 03-dialogs.xml have no user-facing busy "
        "switch block message."
    ),
    "importUnavailable": (
        "Flutter-owned host-capability state in apps/anki/lib/deck_picker_screen.dart "
        "when the active collection repository has no DeckPickerImportProvider. "
        "Pinned AnkiDroid 02-strings.xml import entries describe Android file "
        "import errors and do not report a missing collection import service."
    ),
    "importComplete": (
        "Flutter-owned composite completion snackbar in apps/anki/lib/deck_picker_screen.dart: "
        "its summary is computed by apps/anki/lib/core_collection_flows.dart from "
        "the backend's new/updated counts or collection replacement result. Pinned "
        "Android import messages and Core importing-importing-complete only report "
        "a generic completion and cannot preserve this result summary argument."
    ),
    "importFailed": (
        "Flutter-owned catch-all result in apps/anki/lib/deck_picker_screen.dart "
        "for exceptions from the collection import provider. It intentionally hides "
        "implementation-specific error details and offers Flutter's file-reselect "
        "retry action. Pinned Android import_error_handle_exception includes raw "
        "exception text, while Core importing.ftl failures are format-specific."
    ),
    "importRetry": (
        "Flutter-owned shared retry action used by apps/anki/lib/deck_picker_screen.dart "
        "to reopen the system file picker and apps/anki/lib/shared_decks.dart to "
        "reload an online page. Pinned Android import_error_resolution_try_again "
        "specifically means re-importing a file and cannot label both Flutter actions."
    ),
    "exportDeliveryFailed": (
        "Flutter-owned delivery failure in apps/anki/lib/text_export_ready_dialog.dart "
        "when the selected platform share/save destination throws. Pinned Android "
        "export resources describe export generation and file-system errors, not "
        "this Flutter destination-delivery callback state."
    ),
    "exportTooLarge": (
        "Flutter-owned pending-export storage limit in apps/anki/lib/deck_picker_screen.dart; "
        "the screen cannot retain this generated artifact and directs the user to "
        "choose a smaller deck. Pinned Android export catalog messages do not "
        "describe Flutter's in-memory pending-export store."
    ),
    "exportPendingStoreFull": (
        "Flutter-owned pending-export queue capacity state in "
        "apps/anki/lib/deck_picker_screen.dart. Pinned Android export source has "
        "no Flutter pending-artifact queue; its export storage errors concern "
        "Android file destinations instead."
    ),
    "exportShareTooLarge": (
        "Flutter-owned Linux share-size error in apps/anki/lib/text_export_ready_dialog.dart. "
        "The platform adapter cannot share this artifact and directs the user to "
        "Save; pinned Android export catalogs have no Linux share adapter or "
        "corresponding size state."
    ),
    "exportBinaryShareUnsupported": (
        "Flutter-owned Linux binary-share capability error in "
        "apps/anki/lib/text_export_ready_dialog.dart. It reflects the Linux "
        "platform adapter's lack of binary sharing, which has no equivalent in "
        "the pinned Android export catalogs."
    ),
    "deckOptionsDeckLimitOverrides": (
        "Flutter-owned section heading in apps/anki/lib/deck_options_editor.dart "
        "for the grouped deck-specific and Today-only limit override fields. "
        "Core deck-config.ftl supplies This deck and Today only scope labels, "
        "but no heading for this combined override group."
    ),
    "deckOptionsIgnoreBeforeDateHint": (
        "Flutter-owned date-format hint for the read-only date-picker field in "
        "apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl provides "
        "the ignore-before label and optimization explanation but no date-input "
        "format hint; AnkiDroid delegates this editor to the Core route."
    ),
    "deckOptionsClearIgnoreBeforeDate": (
        "Flutter-owned tooltip for the clear icon attached to the ignore-before "
        "date field in apps/anki/lib/deck_options_editor.dart. Core "
        "deck-config.ftl has the date setting but no clear-field action; the "
        "pinned Core route has no equivalent icon control."
    ),
    "deckOptionsMaximumAnswerSecondsInvalid": (
        "Flutter-owned field validation emitted by apps/anki/lib/deck_options_editor.dart "
        "when the answer-time cap is outside 1..7200 seconds. Core "
        "deck-config.ftl has a recommendation about short questions, not this "
        "hard range error or its bounds."
    ),
    "deckOptionsRelearningStepsInvalid": (
        "Flutter-owned parser error from apps/anki/lib/deck_options_editor.dart "
        "when a relearning step does not match the accepted number and optional "
        "s/m/h/d suffix format. Core deck-config.ftl describes supported delay "
        "units but has no matching invalid-input result."
    ),
    "deckOptionsNewCardOrderUnknown": (
        "Flutter-owned fallback shown by apps/anki/lib/deck_options_editor.dart "
        "for an unknown persisted new-card insertion-order enum, preserving its "
        "numeric value until the user changes it. Core deck-config.ftl lists the "
        "known orders but has no unknown-persisted-value label."
    ),
    "deckOptionsEasyDaysDescription": (
        "Flutter-owned helper sentence above the Easy Days selector in "
        "apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl has the "
        "Easy Days title, weekday labels, and change warnings, but no selector "
        "overview sentence."
    ),
    "deckOptionsFsrsParamSearch": (
        "Flutter-owned label for the app-managed FSRS parameter-search text "
        "field in apps/anki/lib/deck_options_editor.dart. The value is passed "
        "through the Flutter DeckOptionsEditor callback; pinned Core "
        "deck-config.ftl has no parameter-search setting or label."
    ),
    "deckOptionsFsrsDesiredRetentionInvalid": (
        "Flutter-owned validation result emitted by apps/anki/lib/deck_options_editor.dart "
        "when preset or deck retention is not a finite 70..99 percentage. Core "
        "deck-config.ftl has low/high retention advisories, not a hard input "
        "rejection with this range."
    ),
    "deckOptionsFsrsParametersHint": (
        "Flutter-owned hint for the custom manual-parameter field in "
        "apps/anki/lib/deck_options_editor.dart; it documents the vector lengths "
        "accepted by this editor's validator (0, 17, 19, or 21). Core "
        "deck-config.ftl's placeholder text describes default parameters and "
        "the optimizer action, not the accepted input lengths."
    ),
    "deckOptionsFsrsUnlockParameters": (
        "Flutter-owned guarded-edit action in apps/anki/lib/deck_options_editor.dart: "
        "manual FSRS editing is unlocked only after three quick activations. "
        "Core deck-config.ftl warns against manual edits but has no unlock "
        "gesture or corresponding action label."
    ),
    "deckOptionsFsrsRelockParameters": (
        "Flutter-owned action in apps/anki/lib/deck_options_editor.dart that "
        "re-locks the manual FSRS parameter field after its guarded unlock. Core "
        "deck-config.ftl has no matching relock control or label."
    ),
    "deckOptionsFsrsInvalidLength": (
        "Flutter-owned validation branch in apps/anki/lib/deck_options_editor.dart "
        "for manual parameter lists whose length is not 0, 17, 19, or 21. Core "
        "deck-config.ftl's generic invalid-parameters message does not identify "
        "the vector-length condition separated by this Flutter editor."
    ),
    "deckOptionsInvalid": (
        "Flutter-owned aggregate validation message from apps/anki/lib/deck_options_editor.dart "
        "for its combined daily limits, intervals, multipliers, and auto-advance "
        "fields. Core deck-config.ftl has individual advisories and a distinct "
        "FSRS parameter error, not this form-level validation state."
    ),
    "deckOptionsDiscardMessage": (
        "Flutter-owned discard-confirmation body shown by "
        "apps/anki/lib/deck_options_editor.dart when edited deck settings would "
        "be lost. Core deck-config.ftl has a save-before-simulator warning but "
        "no unsaved-editor discard dialog."
    ),
    "deckOptionsUnknownDisplayOrder": (
        "Flutter-owned fallback in apps/anki/lib/deck_options_editor.dart for "
        "an unknown persisted display-order enum. It keeps the stored value "
        "visible and disabled until changed; Core deck-config.ftl only labels "
        "recognized order choices."
    ),
    "deckOptionsHistoricalRetentionInvalid": (
        "Flutter-owned field validation in apps/anki/lib/deck_options_editor.dart "
        "when historical retention is outside the editor's finite 50..100 "
        "percentage range. Core deck-config.ftl describes the setting and gives "
        "a tooltip but has no matching range-error message."
    ),
    "cardInfoLoadFailed": (
        "Flutter-owned FutureBuilder error and retry state in "
        "apps/anki/lib/card_info_screen.dart. The pinned Android Card Info "
        "route delegates to Core's card-info page; Core card-stats.ftl has no "
        "Flutter loader error or retry message."
    ),
    "cardInfoNotFound": (
        "Flutter-owned null-result state in apps/anki/lib/card_info_screen.dart. "
        "The pinned Android Card Info route delegates rendering to Core and "
        "the Core card-stats.ftl catalog has no matching not-found state."
    ),
    "cardInfoTemplate": (
        "Flutter-owned diagnostic label for the persisted template index in "
        "apps/anki/lib/card_info_screen.dart. The pinned Android Card Info "
        "route delegates to Core; Core card-stats.ftl's Card Type label names "
        "the displayed card template, not its raw index."
    ),
    "cardInfoType": (
        "Flutter-owned diagnostic label for the persisted card type code in "
        "apps/anki/lib/card_info_screen.dart. Core card-stats.ftl's Card Type "
        "label is for a human-readable type, not the raw numeric code shown "
        "by this Flutter field."
    ),
    "cardInfoQueue": (
        "Flutter-owned diagnostic label for the persisted queue code in "
        "apps/anki/lib/card_info_screen.dart. The pinned Android Card Info "
        "route delegates to Core and card-stats.ftl contains no raw queue-code "
        "field."
    ),
    "cardInfoDue": (
        "Flutter-owned diagnostic label for the stored scheduler due value in "
        "apps/anki/lib/card_info_screen.dart. Core card-stats.ftl's Position "
        "label is only for new-card position and is not this raw due value."
    ),
    "cardInfoNoteSection": (
        "Flutter-owned section heading for raw note fields and tags in "
        "apps/anki/lib/card_info_screen.dart. Core card-stats.ftl's Note Type "
        "label names the note type, not this custom field-and-tag section."
    ),
    "cardInfoField": (
        "Flutter-owned indexed field label in apps/anki/lib/card_info_screen.dart. "
        "The pinned Android Card Info route delegates to Core, whose "
        "card-stats.ftl catalog has no numbered raw-note-field label."
    ),
    "cardInfoReviewHistory": (
        "Flutter-owned heading for the custom raw review-log list in "
        "apps/anki/lib/card_info_screen.dart. The pinned Android route delegates "
        "the official Card Info history UI to Core; the Flutter list displays "
        "persisted log IDs and is not Core's localized review-log table."
    ),
    "cardInfoNoReviewHistory": (
        "Flutter-owned empty state for the custom review-log list in "
        "apps/anki/lib/card_info_screen.dart. The pinned Android route delegates "
        "Card Info rendering to Core and card-stats.ftl has no matching empty "
        "state for this Flutter list."
    ),
    "databaseCheckNewCardsFixed": (
        "Flutter-owned result from the SQLite repair in "
        "packages/anki_collection_sqlite/lib/src/database_check.dart, where "
        "_fixCardProperties returns the count of due positions it corrected "
        "and the screen reports those completed repairs. The pinned Core "
        "database-check-new-card-high-due selector only reports new cards "
        "whose due number is high and recommends manual repositioning; it "
        "does not describe completed corrections, so using that message here "
        "would misstate the result."
    ),
    "databaseCheckStageOptimize": (
        "Flutter-owned stage label selected by DatabaseCheckStage.optimize in "
        "apps/anki/lib/deck_picker_screen.dart. The pinned Core database-check.ftl "
        "has a final 'Database rebuilt and optimized' result and a 'Rebuilding' "
        "stage, but no optimizing-stage label; the label names the SQLite "
        "optimize stage in packages/anki_collection_sqlite/lib/src/database_check.dart."
    ),
    "databaseCheckNotesProgress": (
        "Flutter-owned counter for the local SQLite note traversal in "
        "apps/anki/lib/deck_picker_screen.dart and "
        "packages/anki_collection_sqlite/lib/src/database_check.dart. The pinned "
        "Core and Android database-check catalogs have only a static 'Checking "
        "notes' stage and no current/total note progress arguments."
    ),
    "databaseCheckFailed": (
        "Flutter-owned catch-all error display in apps/anki/lib/deck_picker_screen.dart "
        "that interpolates a local SQLite exception raised during "
        "packages/anki_collection_sqlite/lib/src/database_check.dart. The pinned Core "
        "database-check.ftl corrupt result is a specific restore-from-backup "
        "instruction with no error argument, not this arbitrary exception state."
    ),
    "databaseCheckNoteTagsFixed": (
        "Flutter-owned completion count for _canonifyEditedTags in "
        "packages/anki_collection_sqlite/lib/src/database_check.dart. The pinned "
        "Core database-check.ftl and Android database-check resources contain no "
        "tag-normalization repair result."
    ),
    "databaseCheckFutureNoteModificationTimesFixed": (
        "Flutter-owned completion count for the future note-modification-time "
        "repair in packages/anki_collection_sqlite/lib/src/database_check.dart. "
        "Core's fixed-invalid-ids message concerns record IDs beyond the "
        "timestamp cutoff and does not report modified note mtime repairs."
    ),
    "databaseCheckNextPositionFixed": (
        "Flutter-owned result emitted when the SQLite check recalculates the "
        "collection nextPos value in _updateNextNewPosition in "
        "packages/anki_collection_sqlite/lib/src/database_check.dart. The pinned "
        "Core database-check.ftl reports no next-new-card-position repair."
    ),
    "databaseCheckMissingCardsRegenerated": (
        "Flutter-owned completion count for recreating cards from their note "
        "templates in packages/anki_collection_sqlite/lib/src/database_check.dart. "
        "Core database-check.ftl's missing-template message deletes cards with "
        "unavailable templates, the opposite operation, and has no regenerated "
        "card result."
    ),
    "databaseCheckNotetypesRecovered": (
        "Flutter-owned count-only recovery result from _recoverNotetypes in "
        "packages/anki_collection_sqlite/lib/src/database_check.dart. Core's "
        "database-check-notetypes-recovered explains that fields and card design "
        "were lost and recommends backup restoration, while the Flutter key only "
        "reports the number of recovered note types; the Core warning is not an "
        "equivalent translation for this result."
    ),
    "noteEditorLoadError": (
        "Flutter-owned load failure from the FutureBuilder state in "
        "apps/anki/lib/note_editor_screen.dart. The pinned Core adding.ftl and "
        "AnkiDroid 02-strings.xml expose no matching editor-load error or retry state."
    ),
    "noteEditorSaveError": (
        "Flutter-owned generic save failure shown by apps/anki/lib/note_editor_screen.dart "
        "when the NoteEditorPort save throws. The pinned Core adding.ftl has "
        "field-validation messages, not this storage exception and retry action."
    ),
    "noteEditorCommittedRetryError": (
        "Flutter-owned recovery message in apps/anki/lib/note_editor_screen.dart "
        "for a note already committed to the collection when the local storage "
        "write fails. The pinned Core and AnkiDroid note-editor catalogs do not "
        "have this two-phase commit failure state."
    ),
    "noteEditorAddBasicType": (
        "Flutter-owned combined action-and-type label in "
        "apps/anki/lib/note_editor_screen.dart. Core notetypes.ftl has separate "
        "Add and Basic note-type names, but no matching combined action label; "
        "the message is kept as one app value rather than composing untranslated pieces."
    ),
    "noteEditorAddClozeType": (
        "Flutter-owned combined action-and-type label in "
        "apps/anki/lib/note_editor_screen.dart. Core notetypes.ftl has separate "
        "Add and Cloze note-type names, but no matching combined action label."
    ),
    "noteEditorAddImageOcclusionType": (
        "Flutter-owned action for creating an Image Occlusion type in "
        "apps/anki/lib/note_editor_screen.dart. Core notetypes.ftl has separate "
        "image-occlusion terms and generic Add Note Type, but no matching combined action."
    ),
    "noteEditorRemoveCurrentType": (
        "Flutter-owned operation on the currently selected editor type in "
        "apps/anki/lib/note_editor_screen.dart. Core notetypes.ftl's remove labels "
        "ask about deleting the note type and all its cards or removing an unused "
        "type; neither names this route's current-type operation."
    ),
    "noteEditorRestoreCurrentType": (
        "Flutter-owned restore action for the current note type in "
        "apps/anki/lib/note_editor_screen.dart. Core card-templates.ftl's "
        "restore-to-default message resets fields/templates and warns about lost "
        "content, which is a different operation."
    ),
    "noteEditorTagName": (
        "Flutter-owned field label for the add-tag editor in "
        "apps/anki/lib/note_editor_screen.dart. The pinned Android 02-strings.xml "
        "has Add tag and tag-editor feedback, and Core browsing.ftl has a tag-rename "
        "warning, but none labels this input as Tag name."
    ),
    "noteEditorEmptyTag": (
        "Flutter-owned empty-input validation for the add-tag editor in "
        "apps/anki/lib/note_editor_screen.dart. The pinned Android tag resources "
        "and Core browsing.ftl contain no empty-name validation for adding a tag."
    ),
    "noteEditorDeckLoadError": (
        "Flutter-owned deck-list load error in apps/anki/lib/note_editor_screen.dart. "
        "Core decks.ftl and AnkiDroid's pinned note-editor resources contain no "
        "deck-picker load-error state for this editor."
    ),
    "noteEditorNoDecks": (
        "Flutter-owned empty selectable-deck state in apps/anki/lib/note_editor_screen.dart. "
        "Core decks.ftl's [no deck] placeholder is a picker value, not this no-options "
        "empty state; the pinned Android note-editor catalog has no equivalent."
    ),
    "noteEditorNoDeckMatches": (
        "Flutter-owned search-empty state for the selectable-deck list in "
        "apps/anki/lib/note_editor_screen.dart. Core decks.ftl and pinned Android "
        "note-editor resources contain no no-matching-decks search state."
    ),
    "noteEditorValidationError": (
        "Flutter-owned fallback when the local note-field validator returns an "
        "unclassified error in apps/anki/lib/collection_card_browser_controller.dart. "
        "Core adding.ftl reports specific conditions such as missing cloze deletions "
        "and cannot supply this generic Flutter fallback."
    ),
    "noteEditorMissingCloze": (
        "Flutter-owned blocking validation in apps/anki/lib/collection_card_browser_controller.dart. "
        "Core adding-you-have-a-cloze-deletion-note contains the same finding but ends "
        "with 'Proceed?' because Core presents it as a confirmation; Flutter uses this "
        "text as a validation error and does not offer that confirmation."
    ),
    "noteEditorAddedCards": (
        "Flutter-owned success snackbar in apps/anki/lib/note_editor_screen.dart "
        "that reports the created-card count. The pinned Android 02-strings.xml "
        "contains only a no-cards-created error, not a successful count result, and "
        "Core adding.ftl has no matching success message."
    ),
    "browserApply": (
        "Flutter-owned action button for committing the Browser's filter-dialog "
        "state in apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml and Core browsing.ftl have no matching Apply label "
        "for this filter-sheet interaction."
    ),
    "browserHistoryFiltered": (
        "Flutter-owned history-row summary for a search entry that contains "
        "structured filters in apps/anki/lib/card_browser_screen.dart. Android "
        "SearchHistory stores the query but has no localized filtered-history "
        "label, and Core browsing.ftl's '(filtered)' describes card state instead."
    ),
    "browserSelectedDeck": (
        "Flutter-owned label for the currently selected deck on the Browser "
        "filter control in apps/anki/lib/card_browser_screen.dart. The pinned "
        "Android CardBrowserFragment uses selected-deck text only in its no-cards "
        "message, and Core has no matching 'Deck: {name}' selection label."
    ),
    "browserCollectionAction": (
        "Flutter-owned fallback label used when the collection undo controller "
        "has no operation name in apps/anki/lib/card_browser_screen.dart. The "
        "pinned Core undo.ftl requires an action value for its Undo/undone labels "
        "and has no generic 'collection action' value."
    ),
    "browserCollectionOperationCompleted": (
        "Flutter-owned snackbar for a successful undoable collection operation "
        "in apps/anki/lib/card_browser_screen.dart. Core undo.ftl's "
        "undo-action-undone reports an undo result, whereas this snackbar reports "
        "the original operation's completion."
    ),
    "browserUndoNoteEdit": (
        "Flutter-owned menu action for reverting note-editor changes from the "
        "Browser in apps/anki/lib/card_browser_screen.dart. The pinned Core "
        "undo.ftl labels collection operation undo with a dynamic action name and "
        "does not expose this note-update menu action."
    ),
    "deckOptionsTodayLimitsNotSaved": (
        "Flutter-owned save-race result in apps/anki/lib/deck_options_editor.dart: "
        "the collection day changed during the asynchronous write, so the app "
        "declines to claim today's limits were applied. Core deck-config.ftl has "
        "no collection-day-change or failed-temporary-limit result."
    ),
    "deckOptionsSaved": (
        "Flutter-owned completion snackbar emitted after DeckOptionsEditor saves "
        "through its editor port in apps/anki/lib/deck_picker_screen.dart. Core "
        "deck-config.ftl provides a Save button label but no post-save snackbar."
    ),
    "deckOptionsSaveFailed": (
        "Flutter-owned storage failure shown when the DeckOptionsEditor save "
        "port throws in apps/anki/lib/deck_options_editor.dart. Core "
        "deck-config.ftl contains validation warnings but no generic save-exception "
        "message for this asynchronous editor."
    ),
    "deckOptionsFsrsOptimizeFailed": (
        "Flutter-owned catch-all failure from the asynchronous FSRS optimizer in "
        "apps/anki/lib/deck_options_editor.dart. The pinned Core deck-config.ftl "
        "has specific precondition messages such as no reviews, but no matching "
        "generic operation-failed result."
    ),
    "deckOptionsFsrsOptimized": (
        "Flutter-owned success snackbar after all presets finish optimization in "
        "apps/anki/lib/deck_picker_screen.dart. Core deck-config.ftl labels the "
        "Optimize All Presets button and per-preset progress, but has no matching "
        "completion snackbar."
    ),
    "deckOptionsFsrsOptimizationCancelled": (
        "Flutter-owned cancellation result from the cancellable optimization job "
        "in apps/anki/lib/deck_options_editor.dart. The pinned Core deck-config.ftl "
        "has no cancellation result message."
    ),
    "deckOptionsFsrsOptimizationCancelling": (
        "Flutter-owned pending-cancel status while its asynchronous optimization "
        "job stops in apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl "
        "has no cancellation-in-progress label."
    ),
    "deckOptionsFsrsOptimizationProgressLabel": (
        "Flutter-owned accessibility label for the optimization progress control "
        "in apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl exposes "
        "textual per-preset progress, not this semantic label."
    ),
    "deckOptionsFsrsCheckingImprovement": (
        "Flutter-owned combined progress label in apps/anki/lib/deck_options_editor.dart: "
        "it joins Core's Checking for improvement stage with a localized review-count "
        "phrase and separator. Neither Core deck-config.ftl nor statistics.ftl has "
        "this combined message, so mapping only one fragment would lose information."
    ),
    "deckOptionsFsrsComputeFailed": (
        "Flutter-owned catch-all result for its FSRS parameter-computation task in "
        "apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl has specific "
        "review-history preconditions and no matching generic computation failure."
    ),
    "deckOptionsFsrsComputeCancelled": (
        "Flutter-owned cancellation result from the cancellable FSRS parameter "
        "computation in apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl "
        "has no cancellation result message."
    ),
    "deckOptionsFsrsComputeCancelling": (
        "Flutter-owned pending-cancel status for the FSRS parameter computation "
        "in apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl has no "
        "cancellation-in-progress label."
    ),
    "deckOptionsFsrsComputeProgressLabel": (
        "Flutter-owned accessibility label for the parameter-computation progress "
        "control in apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl "
        "has no semantic label for this Flutter task widget."
    ),
    "deckOptionsFsrsParametersUnsaved": (
        "Flutter-owned dirty-state warning in apps/anki/lib/deck_options_editor.dart "
        "after computed FSRS parameters have not yet been persisted. Core "
        "deck-config.ftl has a save-before-simulator warning but no equivalent "
        "computed-but-unsaved state label."
    ),
    "deckOptionsFsrsHealthCheckCollectionWide": (
        "Flutter-owned explanation in apps/anki/lib/deck_options_editor.dart that "
        "the health-check preference is shared collection-wide while calculation "
        "runs only for the current preset. Core deck-config.ftl has separate health "
        "checkbox/tooltips but no message combining these scope facts."
    ),
    "deckOptionsFsrsHealthCheckSaveFailed": (
        "Flutter-owned persistence error for the collection-wide health-check "
        "setting in apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl "
        "contains no failure message for saving this app-managed preference."
    ),
    "deckOptionsFsrsLegacyCancelling": (
        "Flutter-owned pending-cancel state for the legacy FSRS evaluation task "
        "in apps/anki/lib/deck_options_editor.dart. The pinned Core deck-config.ftl "
        "contains no legacy-evaluation task or cancellation label."
    ),
    "deckOptionsFsrsLegacyCancelled": (
        "Flutter-owned terminal state for the legacy FSRS evaluation task in "
        "apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl contains no "
        "legacy-evaluation cancellation result."
    ),
    "deckOptionsFsrsLegacyProgressLabel": (
        "Flutter-owned accessibility label for the legacy FSRS evaluation progress "
        "control in apps/anki/lib/deck_options_editor.dart. Core deck-config.ftl "
        "contains no legacy-evaluation progress widget or label."
    ),
    "deckOptionsFsrsLegacyFailed": (
        "Flutter-owned catch-all failure for the legacy FSRS evaluation task in "
        "apps/anki/lib/deck_options_editor.dart. The pinned Core deck-config.ftl "
        "contains no legacy-evaluation operation or matching failure result."
    ),
    "deckOptionsFsrsLegacyResult": (
        "Flutter-owned formatted output from the legacy FSRS evaluation task in "
        "apps/anki/lib/deck_options_editor.dart. It displays computed log-loss and "
        "binned RMSE values, and Core deck-config.ftl has no legacy evaluation "
        "result with these two computed arguments."
    ),
    "deckOptionsSavedButFsrsReloadFailed": (
        "Flutter-owned partial-success state in apps/anki/lib/deck_options_editor.dart: "
        "the preset save completed but the follow-up FSRS reload failed. Core "
        "deck-config.ftl has no matching split save/reload outcome."
    ),
    "browserFilters": (
        "Flutter-owned title for the combined filter sheet in "
        "apps/anki/lib/card_browser_screen.dart. Android 07-cardbrowser.xml "
        "has separate filter labels, and Core browsing.ftl's Sidebar filter "
        "is a sidebar section heading, not this combined filter sheet title."
    ),
    "browserHistoryEdit": (
        "Flutter-owned action for editing a recent search-history entry in "
        "apps/anki/lib/card_browser_screen.dart. Android 07-cardbrowser.xml's "
        "saved-search resources cover saved-query management, not editing a "
        "transient recent-history entry; Core browsing.ftl has no equivalent "
        "history-row edit action."
    ),
    "browserHistoryRemove": (
        "Flutter-owned action for removing a recent search-history entry in "
        "apps/anki/lib/card_browser_screen.dart. Android "
        "07-cardbrowser.xml's delete-success text is for persistent saved "
        "searches, not transient history; Core browsing.ftl has no history "
        "removal action."
    ),
    "browserSubmitSavedSearch": (
        "Flutter-owned action to submit the query represented by a saved "
        "search row in apps/anki/lib/card_browser_screen.dart. The pinned "
        "Android 07-cardbrowser.xml offers saved-search selection but has no "
        "row-level submit action label; Core browsing.ftl has no equivalent."
    ),
    "browserApplySavedSearch": (
        "Flutter-owned action to load a saved query into the search editor in "
        "apps/anki/lib/card_browser_screen.dart. Android "
        "07-cardbrowser.xml has no apply-for-editing saved-search action, and "
        "Core browsing.ftl's Update with Current Search performs the opposite "
        "direction."
    ),
    "browserBulkActions": (
        "Flutter-owned menu heading for the custom bulk-action menu in "
        "apps/anki/lib/card_browser_screen.dart. Android 07-cardbrowser.xml "
        "defines individual browser actions but no selected-cards menu heading; "
        "Core browsing.ftl has no equivalent menu title."
    ),
    "browserLoading": (
        "Flutter-owned asynchronous Browser loading state in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml and Core browsing.ftl contain no loading-cards "
        "status label."
    ),
    "browserLoadFailed": (
        "Flutter-owned Browser search/load failure state in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml has no card-load error message, and Core "
        "browsing.ftl contains search syntax errors rather than this async "
        "route failure."
    ),
    "browserActionFailed": (
        "Flutter-owned catch-all Browser action failure in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml and Core browsing.ftl define no generic failure "
        "for this Browser route's row or bulk actions."
    ),
    "browserColumnOptionsForColumn": (
        "Flutter-owned per-column options semantics label in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml labels the Manage Columns screen but has no "
        "column-specific options label; Core browsing.ftl has no per-column "
        "options control."
    ),
    "browserMoveColumnUp": (
        "Flutter-owned accessible reorder action in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml uses active-column drag ordering and has no Move Up "
        "label; Core browsing.ftl has no column reorder commands."
    ),
    "browserMoveColumnDown": (
        "Flutter-owned accessible reorder action in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml uses active-column drag ordering and has no Move "
        "Down label; Core browsing.ftl has no column reorder commands."
    ),
    "browserSelectRow": (
        "Flutter-owned row-selection semantics label in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml has Select All/Select None actions but no per-row "
        "selection label; Core browsing.ftl has no row-checkbox control."
    ),
    "browserNoSavedSearches": (
        "Flutter-owned empty saved-search state in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml provides saved-search list/create/delete text but "
        "no empty-state message; Core browsing.ftl names the Saved Searches "
        "section but defines no empty state."
    ),
    "browserNoCards": (
        "Flutter-owned empty search-results state in "
        "apps/anki/lib/card_browser_screen.dart. Android 07-cardbrowser.xml's "
        "No cards found in deck message is deck-specific, while this message "
        "covers any browser search/filter result; Core browsing.ftl has no "
        "generic empty-results message."
    ),
    "browserNoNotes": (
        "Flutter-owned empty note-search results state in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml has only a deck-specific empty card result, and "
        "Core browsing.ftl has no empty note-results message."
    ),
    "browserPreviewTitle": (
        "Flutter-owned AppBar title for the dedicated preview route in "
        "apps/anki/lib/card_browser_preview_screen.dart. The pinned Android "
        "02-strings.xml has a Preview button and preview-control labels but no "
        "preview-page title; Core browsing.ftl has a Preview Selected Card "
        "action label, not a route heading."
    ),
    "browserPreviewLoadFailed": (
        "Flutter-owned preview-route loading error in "
        "apps/anki/lib/card_browser_preview_screen.dart, including collection "
        "change recovery guidance. A search of the pinned Android resource "
        "catalogs and Core FTL catalogs found no corresponding preview-load "
        "failure or collection-change message."
    ),
    "browserPreviewActionFailed": (
        "Flutter-owned catch-all error for preview card actions in "
        "apps/anki/lib/card_browser_preview_screen.dart. The pinned Android "
        "preview resources and Core browsing.ftl define no matching preview "
        "action-failure state."
    ),
    **{
        key: (
            "Flutter-owned standalone flag-color choice in "
            "apps/anki/lib/card_browser_preview_screen.dart and "
            "apps/anki/lib/card_browser_screen.dart. The pinned Android "
            "11-arrays.xml has gesture action strings (Toggle <color> flag), "
            "not standalone choice labels; Core search-invalid-flag-2 embeds "
            "color names only inside a search-parser error. Neither provides "
            "the standalone label used by this flag picker."
        )
        for key in (
            "browserPreviewFlagRed",
            "browserPreviewFlagOrange",
            "browserPreviewFlagGreen",
            "browserPreviewFlagBlue",
            "browserPreviewFlagPink",
            "browserPreviewFlagTurquoise",
            "browserPreviewFlagPurple",
        )
    },
    "browserAdvancedFieldSearch": (
        "Flutter-only title for the structured field-search dialog in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml has no field-search builder title, and Core "
        "search.ftl contains parser errors rather than this dialog."
    ),
    "browserAdvancedSearchType": (
        "Flutter-only dropdown label for selecting a structured field-search "
        "query type in apps/anki/lib/card_browser_screen.dart. The pinned "
        "Android 07-cardbrowser.xml and Core search.ftl define no query-type "
        "selector UI."
    ),
    "browserAdvancedSearchField": (
        "Flutter-only field-name dropdown label in the structured search "
        "dialog in apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml and Core search.ftl have no equivalent field "
        "selector control."
    ),
    "browserAdvancedSearchText": (
        "Flutter-only text-input label for the structured search dialog in "
        "apps/anki/lib/card_browser_screen.dart. Core search.ftl documents "
        "search parser errors but has no visual query-builder input labels; "
        "Android 07-cardbrowser.xml has only the free-form search hint."
    ),
    "browserAdvancedSearchInsert": (
        "Flutter-only action that inserts a generated field query into the "
        "search bar in apps/anki/lib/card_browser_screen.dart. The pinned "
        "Android 07-cardbrowser.xml and Core search.ftl contain no structured "
        "query insertion action."
    ),
    "browserAdvancedSearchNamedField": (
        "Flutter-only option label for building a named-field search in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Core search.ftl "
        "parses field queries but provides no option label for a query-builder "
        "menu; Android 07-cardbrowser.xml has no such menu."
    ),
    "browserAdvancedSearchExactField": (
        "Flutter-only option label for exact-text field matching in "
        "apps/anki/lib/card_browser_screen.dart. Neither the pinned Android "
        "07-cardbrowser.xml nor Core search.ftl defines this query-builder "
        "choice."
    ),
    "browserAdvancedSearchEmptyField": (
        "Flutter-only option label for empty-field queries in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml and Core search.ftl provide no structured "
        "empty-field builder choice."
    ),
    "browserAdvancedSearchNonEmptyField": (
        "Flutter-only option label for non-empty-field queries in "
        "apps/anki/lib/card_browser_screen.dart. The pinned Android "
        "07-cardbrowser.xml and Core search.ftl provide no structured "
        "non-empty-field builder choice."
    ),
    "browserAdvancedSearchEitherEmptyField": (
        "Flutter-only option label for a field query that accepts either an "
        "empty or non-empty value in apps/anki/lib/card_browser_screen.dart. "
        "The pinned Android 07-cardbrowser.xml and Core search.ftl have no "
        "equivalent query-builder choice."
    ),
    "back": (
        "Used as the Flutter template editor's navigation-back tooltip and icon "
        "semantics label in apps/anki/lib/card_template_editor_screen.dart. The "
        "pinned Android resource previewer_back is separately mapped to the "
        "Reviewer action; Core's exact English notetypes-back-field names the "
        "card back field, so neither is the matching source for this route label."
    ),
    **{
        key: "Passed by Flutter's CollectionInitialTextProvider as a default collection/model label; the pinned Android source exposes these labels as Core collection data rather than translatable Android string resources."
        for key in (
            "collectionDefaultDeck",
            "collectionBasic",
            "collectionBasicTyping",
            "collectionBasicReversed",
            "collectionBasicOptionalReversed",
            "collectionCloze",
            "collectionFront",
            "collectionAddReverse",
            "collectionText",
            "collectionBackExtra",
            "collectionComments",
            "collectionCardOne",
            "collectionCardTwo",
            "collectionImageOcclusion",
            "collectionOcclusions",
            "collectionImage",
            "collectionHeader",
            "collectionToggleMasks",
            "collectionImageOcclusionError",
        )
    },
    **{
        key: "Flutter localizes these Deck Picker/Browser undo action names and completion labels. The pinned Android source calls the Core undoLabel()/translation API for this surface and defines no corresponding Android XML resource, so no AnkiDroid string-resource mapping exists."
        for key in (
            "collectionUndoLabelEditNote",
            "collectionUndoLabelSuspendCards",
            "collectionUndoLabelBuryCards",
            "collectionUndoLabelDeleteCards",
            "collectionUndoLabelUnburyCards",
            "collectionUndoLabelEmptyFilteredDeck",
            "collectionUndoLabelBuildFilteredDeck",
            "collectionUndoLabelExtendStudyLimits",
            "collectionUndoLabelChangeDeckDescription",
            "collectionUndoLabelChangeDeckLimits",
            "collectionUndoLabelChangeDeckOptions",
            "collectionUndoLabelCreateDeck",
            "collectionUndoLabelDeleteDeck",
            "collectionUndoLabelRenameDeck",
            "collectionUndoLabelSetCardFlag",
            "collectionOperationCompleted",
            "collectionOperationUndone",
            "collectionOperationUndo",
            "collectionOperationRedo",
            "collectionUndoCustomOperation",
        )
    },
    **{
        "fsrsSimulatorWorkloadTitle": "Flutter-owned title in lib/fsrs_simulator_dialog.dart for the multi-retention workload comparison mode. The pinned Core deck-config.ftl has a single minimum-recommended-retention simulator action, not this side-by-side workload mode.",
        "fsrsSimulatorCompare": "Flutter-owned action in lib/fsrs_simulator_dialog.dart that compares multiple desired-retention values. The pinned Core deck-config.ftl has no workload-comparison action; its simulator controls one retention value.",
        "fsrsSimulatorSingleMode": "Flutter-owned mode selector in lib/fsrs_simulator_dialog.dart. The pinned Core deck-config.ftl has no single-versus-workload mode choice.",
        "fsrsSimulatorWorkloadMode": "Flutter-owned mode selector in lib/fsrs_simulator_dialog.dart. The pinned Core deck-config.ftl has no workload-comparison mode choice.",
        "fsrsSimulatorDay": "Flutter-owned generated table/chart label in lib/fsrs_simulator_dialog.dart for numbered simulation days. The pinned Core deck-config.ftl has weekday labels for Easy Days but no numbered simulation-day label.",
        "fsrsSimulatorRunning": "Flutter-owned asynchronous state label in lib/fsrs_simulator_dialog.dart while its simulator request is running. The pinned Core deck-config.ftl has a Simulate action but no matching in-progress status string.",
        "fsrsSimulatorFailed": "Flutter-owned request failure message in lib/fsrs_simulator_dialog.dart for the Flutter simulator API. The pinned Core deck-config.ftl defines no generic simulator failure message.",
        "fsrsSimulatorRetentionError": "Flutter-owned input validation in lib/fsrs_simulator_dialog.dart for its 70%-99% accepted retention range. The pinned Core deck-config.ftl defines no equivalent range-validation message.",
        "fsrsSimulatorReviews": "Flutter-owned chart series label in lib/fsrs_simulator_dialog.dart for combined reviews and new cards. Core's deck-config.ftl labels its simulator review-count metric only, so it does not name this combined series.",
        "fsrsSimulatorChartDescription": "Flutter-owned accessibility description in lib/fsrs_simulator_dialog.dart explaining that chart values are also available in its results table. No equivalent accessibility description exists in the pinned Core deck-config.ftl.",
        "fsrsSimulatorResults": "Flutter-owned heading for the results table in lib/fsrs_simulator_dialog.dart. The pinned Core deck-config.ftl contains no simulator results-table heading.",
        "fsrsSimulatorBaseline": "Flutter-owned label in lib/fsrs_simulator_dialog.dart for its reviewless-retention comparison baseline. The pinned Core deck-config.ftl has no reviewless baseline metric.",
        "fsrsSimulatorUnsavedTitle": "Flutter-owned title in lib/fsrs_simulator_dialog.dart for the guard shown when FSRS parameters are unsaved. The pinned Core deck-config.ftl has no simulator-specific unsaved-parameter guard.",
        "fsrsSimulatorUnsavedMessage": "Flutter-owned guard copy in lib/fsrs_simulator_dialog.dart explaining that simulation uses saved preset parameters. The pinned Core deck-config.ftl has no equivalent simulator guard flow.",
        "fsrsSimulatorContinue": "Flutter-owned action in lib/fsrs_simulator_dialog.dart that continues with saved preset values after the unsaved-parameter guard. The pinned Core deck-config.ftl has no matching action.",
        "fsrsSimulatorUseOptions": "Flutter-owned action in lib/fsrs_simulator_dialog.dart that applies simulator settings to the Deck Options screen. Core's deck-config.ftl Save Changes to Preset action instead overwrites the preset from simulator state and has different behavior.",
        "fsrsSimulatorWorkloadReviewLimitInfo": "Flutter-owned explanation in lib/fsrs_simulator_dialog.dart that workload comparisons simulate with a high review limit. The pinned Core deck-config.ftl has no workload-comparison mode or this limit explanation.",
        "fsrsSimulatorCurrentRetention": "Flutter-owned value label in lib/fsrs_simulator_dialog.dart that displays the selected deck's current desired retention. Core's deck-config.ftl predicted-minimum-recommended-retention label describes a different value and is mapped separately.",
        "filteredDeckOptions": "Flutter-owned AppBar title in lib/deck_picker_screen.dart for its custom filtered-deck builder. The pinned Core ftl/core/decks.ftl documents and labels individual filtered-deck option controls but defines no title for this Flutter route; the Android XML catalogs have no matching title resource.",
        "filteredDeckBuildFailed": "Flutter-owned fallback error in lib/deck_picker_screen.dart's filtered-deck builder, shown after any build exception. The pinned Core ftl/core/decks.ftl message decks-filtered-deck-search-empty covers only an empty result set, not this catch-all failure state, and Android XML has no corresponding builder error resource.",
        **{
            key: f"Flutter-owned Review Reminders state in lib/review_reminders_screen.dart, lib/review_reminder_service.dart, or lib/review_reminder_notifications.dart. The pinned Android 10-preferences.xml supplies add/edit/empty-state copy and 12-dont-translate.xml has only the untranslated channel name (commented as still in development); none provides this error, permission, scheduler-platform or notification copy. The pinned Core ftl/core catalogs have no Review Reminder message equivalent. Key: {key}."
            for key in (
                "reminderProfileUnavailable",
                "reminderTapReadFailed",
                "reminderProfileOpenFailed",
                "reminderProfileOpenedRestoreFailed",
                "reminderTimePickerHelp",
                "reminderThresholdHelp",
                "reminderThresholdInvalid",
                "reminderSavedScheduled",
                "reminderSavedPermissionDenied",
                "reminderSavedUnsupported",
                "reminderSavedDisabled",
                "reminderSchedulingFailed",
                "reminderPersistenceFailed",
                "reminderSaveFailed",
                "reminderDeleted",
                "reminderDeleteSchedulingFailed",
                "reminderDeletePersistenceFailed",
                "reminderTogglePermissionDenied",
                "reminderUpdateFailed",
                "reminderPermissionGranted",
                "reminderPermissionDenied",
                "reminderPermissionUnsupported",
                "reviewRemindersLoadFailed",
                "reviewReminderNotificationTitle",
                "reviewReminderNotificationBody",
                "reviewReminderChannelDescription",
                "reviewReminderAvailable",
                "reviewReminderWebUnavailable",
                "reviewReminderLinuxUnavailable",
                "reviewReminderWindowsUnavailable",
                "reviewReminderUnavailable",
                "reviewReminderUnsupportedThreshold",
                "reviewReminderNotificationUnavailable",
                "reviewReminderSchedulingUnavailable",
                "reviewReminderIosUnavailable",
                "reviewReminderMacosUnavailable",
            )
        },
    },
}

# Unit16 source-parity review for the new base. These labels describe Flutter
# states or report structures that have no equivalent source resource. Keep
# each key explicit so a newly added string cannot silently inherit ownership.
for key in (
    "cardInfoStatsSection",
):
    APP_OWNED_EVIDENCE[key] = (
        "Section heading for the Flutter-only statistics subsection in "
        "apps/anki/lib/card_info_screen.dart. Pinned AnkiDroid delegates Card "
        "Info rendering to Core, and card-stats.ftl provides field labels but "
        "no matching section heading."
    )

for key in (
    "mediaCheckFailed",
    "mediaCheckUnavailable",
    "mediaCheckMissing",
    "mediaCheckUnused",
    "mediaCheckNoMissing",
    "mediaCheckNoUnused",
    "mediaCheckTrashAvailable",
    "mediaCheckConfirmEmptyTrash",
    "mediaCheckActionFailed",
    "mediaCheckTagged",
):
    APP_OWNED_EVIDENCE[key] = (
        "Flutter Media Check state or feedback in "
        "apps/anki/lib/media_check_screen.dart. The pinned Core "
        "media-check.ftl contains the matching source actions and file-count "
        "messages, but has no Flutter collection-service unavailable/error "
        "state, section heading, trash-success banner, permanent-delete "
        "confirmation, generic host-action error, or tagged-note result; "
        "these strings report those Flutter-specific states."
    )

for key in (
    "emptyCardsFindingReport",
    "emptyCardsPreserveNotes",
    "emptyCardsDeleteConfirmation",
    "emptyCardsLoadFailed",
    "emptyCardsDeleteFailed",
    "emptyCardsDeletedCount",
    "emptyCardsNoteSummary",
):
    APP_OWNED_EVIDENCE[key] = (
        "Flutter Empty Cards loading, safety, or result copy in "
        "apps/anki/lib/empty_cards_screen.dart. Pinned Core "
        "empty-cards.ftl has the route title, action, and empty state, but "
        "does not expose this client-side progress/error wording, Flutter's "
        "note-preservation choice and irreversible-operation warning, or its "
        "per-note result summary; the plural deletion result is generated by "
        "the Flutter collection operation rather than a Core report."
    )

for key in (
    "statisticsReport",
    "statisticsAnswersToday",
    "statisticsCorrectToday",
    "statisticsReportUnavailable",
    "statisticsReportFailed",
    "statisticsReviewHistory",
    "statisticsDaysAgo",
    "statisticsDaysAhead",
    "statisticsReviewCalendarGraph",
    "statisticsAddedGraph",
    "statisticsIntervalsGraph",
    "statisticsFutureDueGraph",
    "statisticsHoursGraph",
    "statisticsReviewCountsGraph",
    "statisticsReviewTimeGraph",
    "statisticsTrueRetentionGraph",
    "statisticsSearchHint",
    "statisticsDeckFilter",
    "statisticsAllDecks",
    "statisticsGraphBuried",
    "statisticsGraphSuspended",
    "statisticsPeriodToday",
    "statisticsPeriodThreeMonths",
    "statisticsNewCards",
    "statisticsLearningCards",
    "statisticsYoungCards",
    "statisticsMatureCards",
    "statisticsHoursCorrect",
    "statisticsReportDaysLabel",
    "statisticsCalendarFirstDay",
    "statisticsSeparateInactiveCards",
    "statisticsShowFutureBacklog",
    "statisticsSunday",
    "statisticsMonday",
    "statisticsTuesday",
    "statisticsWednesday",
    "statisticsThursday",
    "statisticsFriday",
    "statisticsSaturday",
    "statisticsPreferenceSaveFailed",
    "statisticsPrintFailed",
    "statisticsGraphCardCounts",
    "statisticsPrintItem",
    "statisticsPrintValue",
    "statisticsPrintAnswers",
    "statisticsPrintAnswerTime",
    "statisticsPrintMatureCorrect",
    "statisticsPrintMatureReviewed",
    "statisticsPrintEarlyReview",
    "statisticsPrintSummary",
    "statisticsPrintSumByCard",
    "statisticsPrintSumByNote",
    "statisticsPrintGraphOptions",
    "statisticsPrintFsrs",
    "statisticsPrintRolloverHour",
    "statisticsPrintHour",
    "statisticsPrintButton",
    "statisticsPrintRetention",
):
    APP_OWNED_EVIDENCE[key] = (
        "Flutter-generated report label/state in "
        "apps/anki/lib/statistics_screen.dart. Pinned AnkiDroid's Statistics "
        "route and Core statistics.ftl provide the underlying study concepts, "
        "but no matching Flutter report loader/error status, chart accessible "
        "name, client-side period/deck control, preference feedback, or PDF "
        "table/print-dialog label with this wording. The PDF labels are built "
        "from Flutter's local report model and platform print adapter, not "
        "from Core's browser report resources."
    )

for key in ("statisticsExportPdf", "statisticsPdfExportFailed"):
    APP_OWNED_EVIDENCE[key] = (
        "Flutter-only PDF export action/error in "
        "apps/anki/lib/statistics_screen.dart. The pinned AnkiDroid/Core "
        "Statistics route exposes printing/saving a report as PDF, but does "
        "not offer this separate Flutter file-export flow. Flutter builds the "
        "PDF from its local Statistics report and sends it through the "
        "platform export adapter; this failure text reports errors in that "
        "Flutter-owned conversion/delivery path, which has no source catalog "
        "equivalent."
    )

APP_UNUSED_EVIDENCE = {
    "browserBulkActionCompleted": (
        "This ARB entry has no production Dart call site in the checked Unit16 "
        "worktree: repository search for browserBulkActionCompleted outside "
        "generated localization files, ARB catalogs, and the coverage manifest "
        "finds only the inventory regression assertion. It therefore produces "
        "no shipped Browser UI text and is tracked as unused, not Flutter-owned."
    ),
    "browserBulkActionUndone": (
        "This ARB entry has no production Dart call site in the checked Unit16 "
        "worktree: repository search for browserBulkActionUndone outside "
        "generated localization files, ARB catalogs, and the coverage manifest "
        "finds no application use. It therefore produces no shipped Browser UI "
        "text and is tracked as unused, not Flutter-owned."
    ),
}


def read_xml(path: Path) -> dict[str, tuple[str, str]]:
    if not path.exists():
        return {}
    result = {}
    for element in ET.parse(path).getroot():
        name = element.attrib.get("name")
        if element.tag == "string" and name:
            raw_value = "".join(element.itertext()).strip()
            value = re.sub(
                r"\\([\\'\"nrt])",
                lambda match: {
                    "\\": "\\",
                    "'": "'",
                    '"': '"',
                    "n": "\n",
                    "r": "\r",
                    "t": "\t",
                }[match.group(1)],
                raw_value,
            )
            result[name] = (value, element.tag)
        elif element.tag == "string-array" and name:
            # Array elements have no individual Android resource IDs. Use a
            # stable synthetic suffix so audited ordinal labels can share the
            # same locale lookup and provenance checks as string resources.
            for index, item in enumerate(element.findall("item")):
                value = "".join(item.itertext()).strip()
                result[f"{name}_{index}"] = (value, "string-array-item")
    return result


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def normalize_english(value: str) -> str:
    """Normalize Unicode and whitespace without changing wording or markup."""
    return " ".join(unicodedata.normalize("NFKC", value).split())


def normalize_placeholders(value: str) -> str:
    value = re.sub(r"\{\s*\$[\w-]+\s*\}", "{ARG}", value)
    value = re.sub(r"%\d+\$[sdif]", "{ARG}", value)
    value = re.sub(r"\{[^{}]+\}", "{ARG}", value)
    return normalize_english(value)


def app_argument_names(value: str) -> set[str]:
    """Return Flutter ICU argument names, including plural selectors."""
    return set(re.findall(r"\{([A-Za-z_]\w*)\s*(?:,|\})", value))


def valid_app_translation(value: str, english_value: str) -> bool:
    """Reject dropped arguments and selector APIs the English ARB cannot call."""
    selectors = lambda pattern: {
        (name, kind)
        for name, kind in re.findall(
            r"\{\s*([A-Za-z_]\w*)\s*,\s*(plural|select|selectordinal)\s*,",
            pattern,
        )
    }
    return (
        value.strip().lower() != "placeholder"
        and app_argument_names(english_value) <= app_argument_names(value)
        and selectors(value) <= selectors(english_value)
    )


def read_fluent_messages(path: Path) -> dict[str, str]:
    """Read Fluent patterns, converting supported selectors to ICU syntax.

    Simple message/term references are resolved from the same catalog. Select
    expressions are recursively converted when their variants are parseable;
    plural expressions receive an ICU ``other`` fallback from Fluent's starred
    default variant when the source catalog omits one. Unsupported complex
    patterns are left unmapped instead of being flattened unsafely.
    """
    if not path.exists():
        return {}
    patterns: dict[str, str] = {}
    message_id: str | None = None
    lines: list[str] = []

    def save() -> None:
        if message_id is None:
            return
        value = "\n".join(lines).strip()
        if value:
            patterns[message_id] = value

    for line in path.read_text(encoding="utf-8").splitlines():
        if line and not line[0].isspace() and not line.startswith(("#", "}")):
            match = re.match(r"^(-?[\w-]+)\s*=\s*(.*)$", line)
            if match:
                save()
                message_id = match.group(1)
                lines = [match.group(2)]
                continue
        if message_id is not None and (not line.strip() or line[0].isspace()):
            # Attribute values are a separate Fluent field, not the message value.
            if re.match(r"^\s+\.[\w-]+\s*=", line):
                continue
            lines.append(line.strip())
    save()
    reference = re.compile(r"\{\s*(-?[a-z][\w-]*)\s*\}")
    resolved: dict[str, str] = {}

    def convert_selectors(value: str) -> str | None:
        selector_start = re.compile(r"\{\s*\$([\w-]+)\s*->")
        while match := selector_start.search(value):
            depth = 1
            cursor = match.end()
            while cursor < len(value) and depth:
                if value[cursor] == "{":
                    depth += 1
                elif value[cursor] == "}":
                    depth -= 1
                cursor += 1
            if depth:
                return None
            selector_body = value[match.end() : cursor - 1]
            all_variants = list(
                re.finditer(
                    r"(?m)^([ \t]*)(\*)?\[([\w=-]+)\][ \t]*",
                    selector_body,
                )
            )
            variant_indent = len(all_variants[0].group(1)) if all_variants else 0
            variants = [
                variant
                for variant in all_variants
                if len(variant.group(1)) == variant_indent
            ]
            if not variants:
                return None
            converted_variants = []
            for index, variant in enumerate(variants):
                body_end = (
                    variants[index + 1].start()
                    if index + 1 < len(variants)
                    else len(selector_body)
                )
                variant_text = selector_body[variant.end() : body_end]
                variant_text = " ".join(variant_text.split())
                nested = convert_selectors(variant_text)
                if nested is None:
                    return None
                variant_text = re.sub(
                    r"\{\s*\$([\w-]+)\s*\}", r"{\1}", nested
                )
                converted_variants.append(
                    (variant.group(3), variant_text, bool(variant.group(2)))
                )
            plural_categories = {
                "zero",
                "one",
                "two",
                "few",
                "many",
                "other",
            }
            selector_type = (
                "plural"
                if all(
                    category in plural_categories or category.startswith("=")
                    for category, _, _ in converted_variants
                )
                else "select"
            )
            if selector_type == "plural" and not any(
                category == "other" for category, _, _ in converted_variants
            ):
                default_variant = next(
                    (item for item in converted_variants if item[2]),
                    converted_variants[-1],
                )
                converted_variants.append(("other", default_variant[1], True))
            expression = (
                "{"
                + match.group(1)
                + ", "
                + selector_type
                + ", "
                + " ".join(
                    f"{category}{{{variant_text}}}"
                    for category, variant_text, _ in converted_variants
                )
                + "}"
            )
            value = value[: match.start()] + expression + value[cursor:]
        return value

    def resolve(message: str, stack: frozenset[str]) -> str | None:
        if message in resolved:
            return resolved[message]
        if message in stack or message not in patterns:
            return None
        current = patterns[message]
        next_stack = stack | {message}
        while True:
            match = reference.search(current)
            if not match:
                break
            target = resolve(match.group(1), next_stack)
            if target is None:
                return None
            current = current[: match.start()] + target + current[match.end() :]
        current = convert_selectors(current)
        if current is None:
            return None
        resolved[message] = current
        return current

    result = {}
    for message in patterns:
        value = resolve(message, frozenset())
        if value is not None:
            result[message] = value
    return result


def read_fluent_selector_variant(
    path: Path, message_id: str, quantity: str
) -> str | None:
    """Extract a simple top-level Fluent selector variant.

    Used only for app keys that intentionally display a fixed count (for
    example, the singular ``1 second`` label) while their Core source uses a
    count selector. If the requested quantity is absent, Fluent's starred
    default variant is used.
    """
    if not path.exists():
        return None
    normalized = read_fluent_messages(path).get(message_id)
    if normalized and re.search(r"\{\s*amount\s*,\s*plural\s*,", normalized):
        variant = re.search(rf"(?:^|\s){re.escape(quantity)}\s*\{{", normalized)
        if variant is None:
            variant = re.search(r"(?:^|\s)other\s*\{", normalized)
        if variant is None:
            return None
        start = normalized.index("{", variant.start()) + 1
        depth = 1
        cursor = start
        while cursor < len(normalized) and depth:
            if normalized[cursor] == "{":
                depth += 1
            elif normalized[cursor] == "}":
                depth -= 1
            cursor += 1
        if depth:
            return None
        text = normalized[start : cursor - 1]
        text = re.sub(r"\s*#\s*", "{amount}", text)
        return " ".join(text.split())

    lines = path.read_text(encoding="utf-8").splitlines()
    message_lines: list[str] | None = None
    for line in lines:
        if line and not line[0].isspace() and not line.startswith(("#", "}")):
            match = re.match(r"^(-?[\w-]+)\s*=\s*(.*)$", line)
            if match:
                if match.group(1) == message_id:
                    message_lines = [match.group(2)]
                    continue
                if message_lines is not None:
                    break
        if message_lines is not None and (not line.strip() or line[0].isspace()):
            message_lines.append(line.strip())
    if not message_lines:
        return None
    value = "\n".join(message_lines)
    selector = re.search(r"\{\s*\$[\w-]+\s*->", value)
    if selector is None:
        return None
    depth = 1
    cursor = selector.end()
    while cursor < len(value) and depth:
        if value[cursor] == "{":
            depth += 1
        elif value[cursor] == "}":
            depth -= 1
        cursor += 1
    if depth:
        return None
    variants = read_fluent_selector_variants(value[selector.end() : cursor - 1])
    selected = variants.get(quantity)
    if selected is None:
        selected = next(
            (variant for variant, _ in variants.items() if variant.startswith("*")),
            None,
        )
    return selected


def read_fluent_selector_variants(
    selector_body: str,
    source_variable: str = "amount",
    argument_variable: str = "amount",
) -> dict[str, str]:
    """Read the direct variants of a Fluent selector, preserving categories."""
    all_variants = list(
        re.finditer(r"(?m)^([ \t]*)(\*)?\[([\w=-]+)\][ \t]*", selector_body)
    )
    if not all_variants:
        return {}
    variant_indent = len(all_variants[0].group(1))
    variants = [
        item for item in all_variants if len(item.group(1)) == variant_indent
    ]
    result = {}
    for index, variant in enumerate(variants):
        body_end = (
            variants[index + 1].start()
            if index + 1 < len(variants)
            else len(selector_body)
        )
        text = " ".join(selector_body[variant.end() : body_end].split())
        category = ("*" if variant.group(2) else "") + variant.group(3)
        text = re.sub(
            rf"\{{\s*\${re.escape(source_variable)}\s*\}}",
            "{" + argument_variable + "}",
            text,
        )
        result[category] = text
    return result


def read_fluent_plural_pattern(
    path: Path,
    message_id: str,
    selector_variable: str = "amount",
    argument_variable: str = "count",
    output_selector_variable: str | None = None,
) -> str | None:
    """Convert a direct Fluent selector to an ICU plural ARB pattern."""
    if not path.exists():
        return None
    messages = read_fluent_messages(path)
    value = messages.get(message_id)
    if value is None:
        return None
    output_selector_variable = output_selector_variable or selector_variable
    if re.search(
        rf"\{{\s*{re.escape(selector_variable)}\s*,\s*plural\s*,", value
    ):
        if (
            selector_variable == argument_variable
            and output_selector_variable == selector_variable
        ):
            return value
        value = re.sub(
            rf"\{{\s*{re.escape(selector_variable)}\s*,\s*plural\s*,",
            "{" + output_selector_variable + ", plural,",
            value,
            count=1,
        )
        return re.sub(
            rf"\{{\s*{re.escape(selector_variable)}\s*\}}",
            "{" + argument_variable + "}",
            value,
        )
    selector = re.search(
        rf"\{{\s*\${re.escape(selector_variable)}\s*->", value
    )
    if selector is None:
        return None
    depth = 1
    cursor = selector.end()
    while cursor < len(value) and depth:
        if value[cursor] == "{":
            depth += 1
        elif value[cursor] == "}":
            depth -= 1
        cursor += 1
    if depth:
        return None
    variants = read_fluent_selector_variants(
        value[selector.end() : cursor - 1],
        source_variable=selector_variable,
        argument_variable=argument_variable,
    )
    categories = {
        key.lstrip("*"): text
        for key, text in variants.items()
        if key.lstrip("*") in {
            "zero", "one", "two", "few", "many", "other"
        }
    }
    if not categories:
        return None
    if "other" not in categories:
        fallback = next(
            (text for key, text in variants.items() if key.startswith("*")), None
        )
        if fallback is None:
            return None
        categories["other"] = fallback
    icu = " ".join(f"{category}{{{text}}}" for category, text in categories.items())
    return f"{{{output_selector_variable}, plural, {icu}}}"


CORE_LOCALE_ALIASES = {
    "es_AR": "es",
    "es_ES": "es",
    "fil": "tl",
    "ga": "ga-IE",
    "he": "he",
    "hi": "hi-IN",
    "hy": "hy-AM",
    "nn": "nn-NO",
    "no": "nb-NO",
    "pt": "pt-PT",
    "pt_BR": "pt-BR",
    "pt_PT": "pt-PT",
    "sv": "sv-SE",
    "zh": "zh-CN",
    "zh_CN": "zh-CN",
    "zh_TW": "zh-TW",
}


def core_locale_for_app(locale: str) -> str | None:
    """Resolve app locale tags to exact Core i18n directory names."""
    return CORE_LOCALE_ALIASES.get(locale, locale)


def convert_android_placeholders(value: str, names: list[str]) -> str:
    position = 0

    def replace(match: re.Match[str]) -> str:
        nonlocal position
        index = int(match.group(1)) - 1
        if index < 0 or index >= len(names):
            raise ValueError(f"Android placeholder {match[0]} has no Flutter name")
        position += 1
        name = names[index]
        return name[1:] if name.startswith("=") else "{" + name + "}"

    return re.sub(r"%([1-9]\d*)\$[sdif]", replace, value)


def read_plurals(path: Path) -> dict[str, dict[str, str]]:
    if not path.exists():
        return {}
    result = {}
    for element in ET.parse(path).getroot():
        if element.tag != "plurals" or not element.attrib.get("name"):
            continue
        quantities = {}
        for item in element:
            quantity = item.attrib.get("quantity")
            if not quantity:
                continue
            raw_value = "".join(item.itertext()).strip()
            value = re.sub(
                r"\\([\\'\"nrt])",
                lambda match: {
                    "\\": "\\",
                    "'": "'",
                    '"': '"',
                    "n": "\n",
                    "r": "\r",
                    "t": "\t",
                }[match.group(1)],
                raw_value,
            )
            quantities[quantity] = value
        result[element.attrib["name"]] = quantities
    return result


def mapping_from_description(description: str) -> tuple[str, str] | None:
    match = re.search(r"resource\s+([\w.]+)\s+from\s+([\w-]+\.xml)", description)
    return (match.group(2), match.group(1)) if match else None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--source-checkout",
        type=Path,
        default=DEFAULT_SOURCE_CHECKOUT,
        help=(
            "AnkiDroid checkout at the pinned source commit "
            f"(default: {DEFAULT_SOURCE_CHECKOUT})"
        ),
    )
    parser.add_argument(
        "--require-complete",
        action="store_true",
        help="fail unless every app key is source-mapped or has documented app ownership",
    )
    parser.add_argument(
        "--core-checkout",
        type=Path,
        default=DEFAULT_CORE_CHECKOUT,
        help=(
            "Anki Core checkout at the pinned backend revision "
            f"(default: {DEFAULT_CORE_CHECKOUT})"
        ),
    )
    args = parser.parse_args()
    source_checkout = args.source_checkout.expanduser().resolve()
    source = source_checkout / "AnkiDroid/src/main/res"
    if not source.exists():
        raise SystemExit(
            f"Source resources not found at {source}. Pass --source-checkout with "
            f"an AnkiDroid checkout at pinned commit {SOURCE_COMMIT}."
        )
    actual_commit = subprocess.check_output(
        ["git", "-C", str(source_checkout), "rev-parse", "HEAD"], text=True
    ).strip()
    if actual_commit != SOURCE_COMMIT:
        raise SystemExit(
            f"Expected pinned source commit {SOURCE_COMMIT} in {source_checkout}, "
            f"found {actual_commit}. Check out the pinned AnkiDroid revision and "
            "retry with --source-checkout."
        )
    core_checkout = args.core_checkout.expanduser().resolve()
    core_ftl = core_checkout / "ftl/core"
    core_i18n = core_checkout / "ftl/core-repo/core"
    if not core_ftl.is_dir() or not core_i18n.is_dir():
        raise SystemExit(
            f"Core FTL catalogs not found at {core_ftl} and {core_i18n}. Pass "
            f"--core-checkout with Anki Core at {CORE_COMMIT} and its ftl/core-repo "
            f"submodule at {CORE_I18N_COMMIT}."
        )
    actual_core_commit = subprocess.check_output(
        ["git", "-C", str(core_checkout), "rev-parse", "HEAD"], text=True
    ).strip()
    actual_i18n_commit = subprocess.check_output(
        ["git", "-C", str(core_checkout / "ftl/core-repo"), "rev-parse", "HEAD"],
        text=True,
    ).strip()
    if actual_core_commit != CORE_COMMIT or actual_i18n_commit != CORE_I18N_COMMIT:
        raise SystemExit(
            f"Expected Anki Core {CORE_COMMIT} with i18n submodule "
            f"{CORE_I18N_COMMIT}; found {actual_core_commit} and {actual_i18n_commit} "
            f"in {core_checkout}. Check out both pinned revisions and retry with "
            "--core-checkout."
        )
    backend_versions = (source_checkout / "gradle/libs.versions.toml").read_text()
    if CORE_BACKEND_VERSION not in backend_versions:
        raise SystemExit(
            f"Pinned AnkiDroid source does not declare backend {CORE_BACKEND_VERSION}; "
            "verify the AnkiDroid/Core source pin relationship before regenerating."
        )
    source_root = source / "values"
    english = json.loads((ARB_DIR / "app_en.arb").read_text())
    app_keys = [key for key, value in english.items() if not key.startswith("@") and key != "@@locale" and isinstance(value, str)]

    default_catalogs = {filename: read_xml(source_root / filename) for filename in SOURCE_FILES}
    default_plural_catalogs = {
        filename: read_plurals(source_root / filename) for filename in SOURCE_FILES
    }
    exact_value_candidates: dict[str, list[tuple[str, str]]] = defaultdict(list)
    for filename, catalog in default_catalogs.items():
        for resource_id, (value, _) in catalog.items():
            candidate = (filename, resource_id)
            exact_value_candidates[normalize_english(value)].append(candidate)
            placeholder_key = normalize_placeholders(value)
            if placeholder_key != normalize_english(value):
                exact_value_candidates[placeholder_key].append(candidate)

    core_english: dict[str, list[tuple[str, str]]] = defaultdict(list)
    core_english_messages: dict[tuple[str, str], str] = {}
    for path in sorted(core_ftl.glob("*.ftl")):
        module = path.name
        for message_id, value in read_fluent_messages(path).items():
            if message_id.startswith("-"):
                continue
            core_english_messages[(module, message_id)] = value
            core_english[normalize_placeholders(value)].append((module, message_id))

    resource_mappings: dict[str, tuple[str, str, str]] = {}
    existing_evidence: dict[str, dict] = {}
    locale_fallbacks: dict[str, dict[str, str]] = defaultdict(dict)
    for key in app_keys:
        metadata = english.get(f"@{key}", {})
        explicit = mapping_from_description(metadata.get("description", ""))
        if explicit:
            filename, resource_id = explicit
            resource_mappings[key] = (filename, resource_id, "ARB source description")
        elif key in MANUAL_MAPPINGS:
            manual = MANUAL_MAPPINGS[key]
            resource_mappings[key] = (
                manual["file"],
                manual["resource"],
                "explicit manual mapping with verified placeholder conversion",
            )

    data_dir = APP / "test/data"
    for filename in EXISTING_MANIFESTS:
        existing = json.loads((data_dir / filename).read_text())
        for key, mapping in existing.get("resourceMappings", {}).items():
            project = mapping.get("project")
            is_android_source = project == "AnkiDroid 2.25.3" or (
                project is None and "file" in mapping and "name" in mapping
            )
            is_flutter_owned = project == "Flutter-owned"
            if key in app_keys and (is_android_source or is_flutter_owned):
                existing_evidence[key] = {
                    "manifest": filename,
                    "project": project or "AnkiDroid 2.25.3",
                    "mapping": mapping,
                    "reason": mapping.get("reason"),
                    "coverage": "existing per-screen source localization manifest",
                }
            if key in app_keys and "file" in mapping and "name" in mapping:
                current = (mapping["file"], mapping["name"], f"{filename} explicit mapping")
                prior = resource_mappings.get(key)
                if prior and prior[:2] != current[:2]:
                    raise SystemExit(f"Conflicting explicit mappings for {key}: {prior} vs {current}")
                resource_mappings[key] = current
        for locale_entry in existing.get("locales", []):
            locale = locale_entry.get("locale")
            for fallback in locale_entry.get("fallbacks", []):
                key = fallback.get("key")
                reason = fallback.get("reason")
                if locale and key and reason:
                    locale_fallbacks[locale][key] = reason

    # Exact value equality is usable only when it identifies one resource.
    for key in app_keys:
        if key in resource_mappings:
            continue
        # The only Core exact English `Back` label refers to a note field, not
        # the Flutter route's navigation affordance.
        if key == "back":
            continue
        value = english[key]
        candidates = exact_value_candidates.get(normalize_english(value), [])
        if len(candidates) == 1:
            filename, resource_id = candidates[0]
            resource_mappings[key] = (filename, resource_id, "unique exact English value")

    core_mappings: dict[str, tuple[str, str]] = {}
    for key in app_keys:
        manual = CORE_MANUAL_MAPPINGS.get(key)
        if key in resource_mappings and not manual:
            continue
        if key == "back":
            continue
        if manual:
            core_mappings[key] = (manual["module"], manual["message"])
            continue
        candidates = set(core_english.get(normalize_placeholders(english[key]), []))
        if len(candidates) == 1:
            module, message_id = next(iter(candidates))
            source_value = core_english_messages[(module, message_id)]
            app_variables = re.findall(r"\{([A-Za-z_]\w*)\}", english[key])
            source_variables = re.findall(r"\{\s*\$([\w-]+)\s*\}", source_value)
            # Equal variable identifiers establish a safe ARB binding. Different
            # identifiers require a hand-reviewed variable mapping.
            if app_variables == source_variables:
                core_mappings[key] = (module, message_id)

    mappings: dict[str, dict] = {}
    for key, (filename, resource_id, evidence) in resource_mappings.items():
        manual = MANUAL_MAPPINGS.get(key)
        plural_quantity = manual.get("quantity") if manual else None
        if manual and manual.get("sourceType") == "plural":
            plural = default_plural_catalogs.get(filename, {}).get(resource_id, {})
            value = plural.get(plural_quantity)
            kind = "plural"
        else:
            source_value = default_catalogs.get(filename, {}).get(resource_id)
            value, kind = source_value if source_value else (None, None)
        if value is None:
            continue
        valid_manual = (
            manual is not None
            and (
                manual.get("allowEnglishDifference")
                or normalize_placeholders(value)
                == normalize_placeholders(english[key])
            )
        )
        if (
            kind != "string"
            and not (
                manual and kind in {"plural", "string-array-item"}
            )
        ) or (
            normalize_english(value) != normalize_english(english[key])
            and not valid_manual
        ):
            # Existing mappings with placeholders, plural semantics or modified
            # English copy stay under their established per-screen manifest.
            continue
        source_path = source_root / filename
        mappings[key] = {
            "file": filename,
            "resource": resource_id,
            "english": english[key],
            "sourceEnglish": value,
            "evidence": evidence,
            "sourcePath": f"values/{filename}",
            "sourceSha256": digest(source_path),
        }
        if kind == "plural":
            mappings[key]["sourceType"] = "plural"
            mappings[key]["pluralQuantity"] = plural_quantity
        if manual:
            mappings[key]["manualReason"] = manual["reason"]
            if "placeholderOrder" in manual:
                mappings[key]["placeholderOrder"] = manual["placeholderOrder"]

    core_mapping_records: dict[str, dict] = {}
    for key, (module, message_id) in core_mappings.items():
        if key in mappings:
            # A reviewed Core mapping may be used as fallback when an older
            # Android resource mapping is no longer the value's actual source.
            # Keep a valid accepted Android mapping as the single owner.
            continue
        if (module, message_id) not in core_english_messages:
            raise SystemExit(
                f"Core mapping for {key} references a non-scalar or absent Fluent "
                f"message {module}#{message_id}. Preserve its Fluent semantics or "
                "remove the mapping."
            )
        manual = CORE_MANUAL_MAPPINGS.get(key)
        core_mapping_records[key] = {
            "module": module,
            "message": message_id,
            "english": english[key],
            "sourceEnglish": core_english_messages[(module, message_id)],
            "sourcePath": f"ftl/core/{module}",
            "sourceSha256": digest(core_ftl / module),
            "evidence": (
                "explicit manual Core message mapping"
                if manual
                else "unique exact normalized English Fluent pattern with identical variable identifiers"
            ),
        }
        if manual:
            core_mapping_records[key]["manualReason"] = manual["reason"]
            if manual.get("stripBoldLabelMarkup"):
                core_mapping_records[key]["sourceValueTransform"] = (
                    "remove bold HTML tags and the desktop label's terminal colon"
                )
            if "variables" in manual:
                core_mapping_records[key]["placeholderMap"] = manual["variables"]
            if "selectorQuantity" in manual:
                core_mapping_records[key]["selectorQuantity"] = manual[
                    "selectorQuantity"
                ]
            if manual.get("selectorPlural"):
                core_mapping_records[key]["selectorPlural"] = True
                core_mapping_records[key]["selectorVariable"] = manual.get(
                    "selectorVariable", "amount"
                )
                core_mapping_records[key]["argumentVariable"] = manual.get(
                    "argumentVariable", "count"
                )

    database_check_plural_path = core_ftl / "database-check.ftl"
    database_check_plural = read_fluent_plural_pattern(
        database_check_plural_path,
        "database-check-new-card-high-due",
        selector_variable="count",
        argument_variable="count",
    )
    if (
        database_check_plural is None
        or "{count, plural," not in database_check_plural
        or "one{" not in database_check_plural
        or "other{" not in database_check_plural
    ):
        raise SystemExit(
            "Pinned Core database-check-new-card-high-due selector could not "
            "be preserved as a count-based ICU plural."
        )
    core_selector_fixtures = {
        "database-check-new-card-high-due": {
            "module": "database-check.ftl",
            "message": "database-check-new-card-high-due",
            "sourcePath": "ftl/core/database-check.ftl",
            "sourceSha256": digest(database_check_plural_path),
            "selectorVariable": "count",
            "icuPattern": database_check_plural,
        }
    }

    locale_index = json.loads((data_dir / EXISTING_MANIFESTS[1]).read_text())["locales"]
    locales = []
    for locale_entry in locale_index:
        locale = locale_entry["locale"]
        qualifier = locale_entry["sourceQualifier"]
        arb_name = locale_entry["arb"]
        values = {}
        excluded_keys = {}
        preserved_values = {}
        source_hashes = {}
        invalid_core_values = {}
        locale_root = source / qualifier
        existing_arb = json.loads((ARB_DIR / arb_name).read_text())
        for key, mapping in mappings.items():
            if key in locale_fallbacks.get(locale, {}):
                excluded_keys[key] = locale_fallbacks[locale][key]
                continue
            filename = mapping["file"]
            source_file = locale_root / filename
            local_catalog = read_xml(source_file)
            if mapping.get("sourceType") == "plural":
                local_plural = read_plurals(source_file).get(mapping["resource"], {})
                local_value = local_plural.get(mapping["pluralQuantity"])
                local = (local_value, "plural") if local_value is not None else None
            else:
                local = local_catalog.get(mapping["resource"])
            val = local[0] if local else mapping["sourceEnglish"]
            placeholder_order = mapping.get("placeholderOrder")
            if placeholder_order:
                val = convert_android_placeholders(val, placeholder_order)
                source_english = convert_android_placeholders(
                    mapping["sourceEnglish"], placeholder_order
                )
            else:
                source_english = mapping["sourceEnglish"]
            if local and normalize_english(val) != normalize_english(source_english):
                values[key] = val
            else:
                val = mapping["english"]
                existing_value = existing_arb.get(key)
                if existing_value and existing_value != mapping["english"]:
                    preserved_values[key] = {
                        "value": existing_value,
                        "reason": "preserved from the existing locale ARB; this pinned resource uses English fallback for this locale",
                    }
            if source_file.exists():
                source_hashes[filename] = {
                    "path": f"{qualifier}/{filename}",
                    "sha256": digest(source_file),
                }
        core_locale = core_locale_for_app(locale)
        core_locale_root = core_i18n / core_locale if core_locale else None
        if core_locale_root is not None and not core_locale_root.is_dir():
            core_locale = None
            core_locale_root = None
        core_values = {}
        for key, mapping in core_mapping_records.items():
            source_file = core_locale_root / mapping["module"] if core_locale_root else None
            local_messages = read_fluent_messages(source_file) if source_file else {}
            selector_quantity = mapping.get("selectorQuantity")
            if mapping.get("selectorPlural"):
                local_value = None
                if source_file:
                    selector_variable = mapping.get("selectorVariable", "amount")
                    argument_variable = mapping.get("argumentVariable", "count")
                    local_value = read_fluent_plural_pattern(
                        source_file,
                        mapping["message"],
                        selector_variable=selector_variable,
                        argument_variable=argument_variable,
                    )
                    # Some Core locale catalogs use `amount` where the English
                    # message and Flutter ARB use `count`. Keep the computed
                    # argument API stable by translating that selector name.
                    if local_value is None and selector_variable == "count":
                        local_value = read_fluent_plural_pattern(
                            source_file,
                            mapping["message"],
                            selector_variable="amount",
                            argument_variable=argument_variable,
                            output_selector_variable=argument_variable,
                        )
                if local_value is None and source_file is not None:
                    scalar = local_messages.get(mapping["message"])
                    if scalar is not None and "->" not in scalar:
                        selector_variable = mapping.get(
                            "selectorVariable", "amount"
                        )
                        if re.search(
                            rf"\{{\s*{re.escape(selector_variable)}\s*,\s*plural\s*,",
                            scalar,
                        ):
                            local_value = scalar
                        else:
                            variable_map = CORE_MANUAL_MAPPINGS.get(
                                key, {}
                            ).get("variables", {})
                            source_to_app_variables = {
                                source_name: app_name
                                for app_name, source_name in variable_map.items()
                            }
                            scalar = re.sub(
                                r"\{\s*\$(\w[\w-]*)\s*\}",
                                lambda match: "{"
                                + source_to_app_variables.get(
                                    match.group(1), match.group(1)
                                )
                                + "}",
                                scalar,
                            )
                            local_value = (
                                f"{{{selector_variable}, plural, other{{{scalar}}}}}"
                            )
            elif selector_quantity:
                local_value = (
                    read_fluent_selector_variant(
                        source_file, mapping["message"], selector_quantity
                    )
                    if source_file
                    else None
                )
            else:
                local_value = local_messages.get(mapping["message"])
            if local_value is None or "->" in local_value or re.search(r"\{\s*-", local_value):
                existing_value = existing_arb.get(key)
                if (
                    existing_value
                    and existing_value != english[key]
                    and valid_app_translation(existing_value, english[key])
                ):
                    preserved_values[key] = {
                        "value": existing_value,
                        "reason": "preserved from the existing locale ARB because the pinned Core Fluent catalog has no scalar translation for this message",
                    }
                continue
            core_manual = CORE_MANUAL_MAPPINGS.get(key, {})
            if core_manual.get("stripBoldLabelMarkup"):
                local_value = re.sub(r"</?b>", "", local_value)
                local_value = re.sub(r"[\s\u00a0]*[:：]\s*$", "", local_value).rstrip()
            variable_map = CORE_MANUAL_MAPPINGS.get(key, {}).get("variables", {})
            converted_value = re.sub(
                r"\{\s*\$(\w[\w-]*)\s*\}",
                lambda match: "{" + variable_map.get(match.group(1), match.group(1)) + "}",
                local_value,
            )
            invalid_reason = None
            if re.search(r'\{\s*""\s*\}', converted_value):
                invalid_reason = (
                    "The pinned Core locale's Fluent pattern contains an empty "
                    "string literal that Flutter's ICU parser cannot accept."
                )
            elif not valid_app_translation(converted_value, english[key]):
                missing = sorted(
                    app_argument_names(english[key])
                    - app_argument_names(converted_value)
                )
                invalid_reason = (
                    "The pinned Core locale's Fluent pattern is not safe for the "
                    "Flutter ARB: it contains a translator placeholder."
                    if converted_value.strip().lower() == "placeholder"
                    else "The pinned Core locale's Fluent pattern omits required "
                    f"Flutter argument(s): {', '.join(missing)}."
                )
            if invalid_reason:
                invalid_core_values[key] = (
                    f"{invalid_reason} Use a valid existing app translation or "
                    "the English fallback."
                )
                existing_value = existing_arb.get(key)
                if (
                    existing_value
                    and existing_value != english[key]
                    and valid_app_translation(existing_value, english[key])
                ):
                    preserved_values[key] = {
                        "value": existing_value,
                        "reason": "preserved from the existing locale ARB because the pinned Core translation is not a valid Flutter ARB value",
                    }
                continue
            if normalize_english(converted_value) == normalize_english(english[key]):
                existing_value = existing_arb.get(key)
                if (
                    existing_value
                    and existing_value != english[key]
                    and valid_app_translation(existing_value, english[key])
                ):
                    preserved_values[key] = {
                        "value": existing_value,
                        "reason": "preserved from the existing locale ARB because the pinned Core Fluent catalog uses its English fallback",
                    }
                continue
            core_values[key] = converted_value
            if source_file.exists():
                source_hashes[mapping["module"]] = {
                    "path": f"ftl/core-repo/core/{core_locale}/{mapping['module']}",
                    "sha256": digest(source_file),
                }
        locales.append({"locale": locale, "arb": arb_name, "sourceQualifier": qualifier, "coreSourceLocale": core_locale, "values": {**values, **core_values}, "excludedKeys": excluded_keys, "invalidCoreValues": invalid_core_values, "preservedExistingValues": preserved_values, "sourceFiles": source_hashes})

    existing_source_owned = {}
    known_flutter_owned = {}
    unused_app_keys = {}
    unresolved = []
    for key in app_keys:
        if key in mappings or key in core_mapping_records:
            continue
        evidence = existing_evidence.get(key)
        if evidence and evidence["project"] == "AnkiDroid 2.25.3":
            existing_source_owned[key] = evidence
            continue
        if evidence and evidence["project"] == "Flutter-owned":
            known_flutter_owned[key] = evidence
            if not known_flutter_owned[key].get("reason"):
                known_flutter_owned[key]["reason"] = (
                    known_flutter_owned[key].get("mapping", {}).get("reason")
                )
            continue
        if key in APP_UNUSED_EVIDENCE:
            unused_app_keys[key] = {
                "ownership": "unused",
                "reason": APP_UNUSED_EVIDENCE[key],
            }
            continue
        metadata = english.get(f"@{key}", {})
        description = metadata.get("description", "")
        explicit_app_owned_reason = APP_OWNED_EVIDENCE.get(key)
        ownership = (
            "app-owned"
            if explicit_app_owned_reason
            or any(
                term in description.lower()
                for term in ("app-owned", "flutter-owned")
            )
            else "unresolved"
        )
        record = {
            "key": key,
            "english": english[key],
            "ownership": "app-owned" if ownership == "app-owned" else "missing",
            "reason": description or (
                "No unique exact normalized English or explicit resource mapping was established in the pinned Android string catalogs; source ownership remains unreviewed. Exact-value candidate resources, when present, are listed for manual audit."
                if ownership == "unresolved"
                else explicit_app_owned_reason or description
            ),
            "normalizedEnglish": normalize_english(english[key]),
            "candidateResources": [
                {"file": filename, "resource": resource_id}
                for filename, resource_id in sorted(
                    set(
                        exact_value_candidates.get(
                            normalize_english(english[key]), []
                        )
                        + exact_value_candidates.get(
                            normalize_placeholders(english[key]), []
                        )
                    )
                )
            ],
        }
        if ownership == "app-owned":
            known_flutter_owned[key] = {
                "manifest": (
                    (
                        "packages/anki_collection_sqlite/lib/src/database_check.dart "
                        "and pinned Core database-check.ftl audit"
                        if key.startswith("databaseCheck")
                        else "apps/anki/lib/deck_options_editor.dart, "
                        "apps/anki/lib/deck_picker_screen.dart, and pinned "
                        "Core deck-config.ftl source audit"
                        if key.startswith("deckOptions")
                        else "apps/anki/lib/note_editor_screen.dart, "
                        "apps/anki/lib/collection_card_browser_controller.dart, "
                        "and pinned Core adding.ftl/notetypes.ftl plus Android "
                        "02-strings.xml source audit"
                        if key.startswith("noteEditor")
                        else "apps/anki/lib/card_browser_screen.dart and pinned "
                        "AnkiDroid 07-cardbrowser.xml plus Core browsing.ftl/undo.ftl audit"
                        if key.startswith("browser")
                        else "apps/anki/lib/deck_picker_screen.dart and pinned "
                        "AnkiDroid DeckPickerViewModel/Undo source"
                        if key.startswith(
                            ("collectionUndo", "collectionOperation")
                        )
                        else "apps/anki/lib/card_info_screen.dart and pinned "
                        "AnkiDroid/Core Card Info source audit"
                        if key.startswith("cardInfo")
                        else "apps/anki/lib/app_collection_callbacks.dart and "
                        "pinned AnkiDroid values catalog audit"
                    )
                    if explicit_app_owned_reason
                    else "app_en.arb metadata"
                ),
                "project": "Flutter-owned",
                "reason": record["reason"],
            }
        else:
            unresolved.append(record)

    ownership_counts = {
        "mapped": len(mappings) + len(core_mapping_records) + len(existing_source_owned),
        "appOwned": len(known_flutter_owned),
        "unused": len(unused_app_keys),
        "missing": len(unresolved),
    }
    for locale_entry in locales:
        locale_entry["coverageCounts"] = {
            **ownership_counts,
            "sourceLocalized": len(locale_entry["values"]),
            "preservedExisting": len(locale_entry["preservedExistingValues"]),
            "englishFallback": len(mappings) + len(core_mapping_records)
            - len(locale_entry["values"])
            - len(locale_entry["excludedKeys"])
            - len(locale_entry["preservedExistingValues"]),
        }

    # Write only source-backed, exact scalar translations. Existing descriptions
    # and placeholder metadata are left intact. English remains authoritative.
    for locale_entry in locales:
        if locale_entry["locale"] == "en":
            continue
        path = ARB_DIR / locale_entry["arb"]
        arb = json.loads(path.read_text())
        changed = False
        preserved = locale_entry["preservedExistingValues"]
        for key in BROWSER_DURATION_SINGULAR_KEYS | BROWSER_DURATION_PLURAL_KEYS:
            if key in locale_entry["values"]:
                locale_entry["values"][key] = normalize_browser_duration_value(
                    key, locale_entry["values"][key]
                )
            elif key in preserved:
                preserved[key]["value"] = normalize_browser_duration_value(
                    key, preserved[key]["value"]
                )
                preserved[key]["reason"] += "; its placeholder shape is normalized to match the generated localization API"
                arb[key] = preserved[key]["value"]
                changed = True
        for key, value in locale_entry["values"].items():
            if arb.get(key) != value:
                arb[key] = value
                changed = True
        for key in locale_entry["excludedKeys"]:
            if key in arb:
                del arb[key]
                changed = True
        for key in locale_entry["invalidCoreValues"]:
            if (
                key not in locale_entry["preservedExistingValues"]
                and key in arb
                and arb.get(key) != english.get(key)
            ):
                del arb[key]
                changed = True
        for key in core_mapping_records:
            if (
                key not in locale_entry["values"]
                and key not in locale_entry["preservedExistingValues"]
                and key in arb
                and arb.get(key) != english.get(key)
                and not valid_app_translation(arb[key], english[key])
            ):
                del arb[key]
                changed = True
        if changed:
            path.write_text(json.dumps(arb, ensure_ascii=False, indent=2) + "\n")

    inventory = {
        "source": "AnkiDroid 2.25.3 and Anki Core",
        "sourceCommit": SOURCE_COMMIT,
        "coreSourceCommit": CORE_COMMIT,
        "coreI18nCommit": CORE_I18N_COMMIT,
        "coreBackendVersion": CORE_BACKEND_VERSION,
        "coreSelectorFixtures": core_selector_fixtures,
        "sourceCatalogs": len(list(source.glob("values*/02-strings.xml"))),
        "coreDeckConfigCatalogs": len(list(core_i18n.glob("*/deck-config.ftl"))),
        "coreModuleCount": len(list(core_ftl.glob("*.ftl"))),
        "appLocaleCount": len(locales),
        "appKeyCount": len(app_keys),
        "mappedKeyCount": len(mappings) + len(core_mapping_records),
        "androidMappedKeyCount": len(mappings),
        "coreMappedKeyCount": len(core_mapping_records),
        "existingSourceOwnedKeyCount": len(existing_source_owned),
        "knownFlutterOwnedKeyCount": len(known_flutter_owned),
        "unusedAppKeyCount": len(unused_app_keys),
        "unresolvedKeyCount": len(unresolved),
        "ownershipCounts": ownership_counts,
        "completionGate": "blocked" if unresolved else "complete",
        "resourceMappings": mappings,
        "coreMessageMappings": core_mapping_records,
        "existingSourceOwnedKeys": existing_source_owned,
        "knownFlutterOwnedKeys": known_flutter_owned,
        "unusedAppKeys": unused_app_keys,
        "locales": locales,
        "unresolvedAppKeys": unresolved,
    }
    MANIFEST.write_text(json.dumps(inventory, ensure_ascii=False, indent=2) + "\n")
    print(
        f"Wrote {MANIFEST}: {len(mappings)} directly mapped keys, "
        f"{len(existing_source_owned)} keys covered by existing source manifests, "
        f"{len(known_flutter_owned)} documented Flutter-owned keys, "
        f"{len(unused_app_keys)} unused ARB keys, "
        f"{len(unresolved)} unresolved keys, {len(locales)} locales"
    )
    if args.require_complete and unresolved:
        raise SystemExit(
            f"Unit16 completion audit failed: {len(unresolved)} app keys remain "
            "unresolved. Classify each as source-mapped or document a concrete "
            "Flutter-owned rationale before claiming completion."
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
