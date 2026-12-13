/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = jsonDecode(
    File('test/data/full_locale_coverage_manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final english = jsonDecode(
    File('lib/l10n/app_en.arb').readAsStringSync(),
  ) as Map<String, dynamic>;

  void expectLocalizedArguments(String key, String locale, String value) {
    final arguments = RegExp(r'\{([A-Za-z_]\w*)\s*(?:,|\})');
    final required = arguments
        .allMatches(english[key] as String)
        .map((match) => match.group(1)!)
        .toSet();
    final actual = arguments
        .allMatches(value)
        .map((match) => match.group(1)!)
        .toSet();
    expect(
      actual,
      containsAll(required),
      reason: '$key in $locale must preserve its Flutter arguments',
    );
    expect(
      value.trim().toLowerCase(),
      isNot('placeholder'),
      reason: '$key in $locale must not expose a translator placeholder',
    );
  }

  test(
    'future note mtime repair preserves counts across locale plural rules',
    () async {
      final englishStrings = await AppLocalizations.delegate.load(
        const Locale('en'),
      );
      expect(
        englishStrings.databaseCheckFutureNoteModificationTimesFixed('1'),
        'Corrected future modification times for one note',
      );
      expect(
        englishStrings.databaseCheckFutureNoteModificationTimesFixed('3'),
        'Corrected future modification times for 3 notes',
      );
      final russianFallback = await AppLocalizations.delegate.load(
        const Locale('ru'),
      );
      expect(
        russianFallback.databaseCheckFutureNoteModificationTimesFixed('1'),
        'Corrected future modification times for one note',
      );
      expect(
        russianFallback.databaseCheckFutureNoteModificationTimesFixed('21'),
        'Corrected future modification times for 21 notes',
      );
    },
  );

  test('every mapped locale key matches the pinned source catalog', () async {
    expect(manifest['source'], 'AnkiDroid 2.25.3 and Anki Core');
    expect(
      manifest['sourceCommit'],
      'd9bf072f814a0c37d30a694192593b31ff2df875',
    );
    expect(manifest['sourceCatalogs'], 83);
    expect(manifest['coreDeckConfigCatalogs'], 61);
    expect(manifest['coreModuleCount'], 33);
    expect(manifest['appLocaleCount'], 85);
    expect(
      manifest['coreSourceCommit'],
      'e64c6b1aee3e8d668fb8bbe084beada8e070d985',
    );
    expect(
      manifest['coreI18nCommit'],
      'af7c60d7f1aa1b831eb3b893558e4c625309ac2b',
    );
    expect(manifest['coreBackendVersion'], '0.1.68-anki26.05');
    final selectorFixtures =
        manifest['coreSelectorFixtures'] as Map<String, dynamic>;
    final databaseCheckPlural =
        selectorFixtures['database-check-new-card-high-due']
            as Map<String, dynamic>;
    expect(databaseCheckPlural['module'], 'database-check.ftl');
    expect(databaseCheckPlural['selectorVariable'], 'count');
    expect(databaseCheckPlural['sourcePath'], 'ftl/core/database-check.ftl');
    expect(databaseCheckPlural['icuPattern'], contains('{count, plural,'));
    expect(databaseCheckPlural['icuPattern'], contains('one{'));
    expect(databaseCheckPlural['icuPattern'], contains('other{'));
    expect(
      databaseCheckPlural['sourceSha256'],
      matches(RegExp(r'^[0-9a-f]{64}$')),
    );

    expect(
      english['cardTemplateSaveUnavailable'],
      'This collection can save question, answer, and style edits. '
      'Adding, removing, or reordering templates, inserting fields, and '
      'restoring defaults are not supported here. Use the Anki desktop or '
      'mobile app for those changes.',
      reason: 'keep template-editor limitations clear to end users',
    );
    final mappings = manifest['resourceMappings'] as Map<String, dynamic>;
    final coreMappings =
        manifest['coreMessageMappings'] as Map<String, dynamic>;
    for (final entry in const {
      'deckNameExists': 'error_name_exists',
      'deckDescriptionSaved': 'deck_description_saved',
    }.entries) {
      expect(mappings[entry.key]['file'], '02-strings.xml');
      expect(mappings[entry.key]['resource'], entry.value);
      expect(mappings[entry.key]['manualReason'], isNotEmpty);
    }
    for (final entry in const {
      'preferencesPositionTop': 'answer_buttons_position_labels_0',
      'preferencesPositionBottom': 'answer_buttons_position_labels_1',
      'preferencesPositionHidden': 'answer_buttons_position_labels_2',
    }.entries) {
      expect(mappings[entry.key]['resource'], entry.value);
      expect(mappings[entry.key]['sourceEnglish'], isNotEmpty);
      expect(mappings[entry.key]['manualReason'], isNotEmpty);
    }
    final allMappings = {...mappings, ...coreMappings};
    final locales = (manifest['locales'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final ownershipCounts = manifest['ownershipCounts'] as Map<String, dynamic>;
    expect(
      (ownershipCounts['mapped'] as int) +
          (ownershipCounts['appOwned'] as int) +
          (ownershipCounts['unused'] as int) +
          (ownershipCounts['missing'] as int),
      manifest['appKeyCount'],
    );
    expect(
      manifest['completionGate'],
      (ownershipCounts['missing'] as int) == 0 ? 'complete' : 'blocked',
    );
    expect(locales, hasLength(85));
    expect(
      AppLocalizations.supportedLocales
          .map((locale) => locale.toString())
          .toSet(),
      locales.map((entry) => entry['locale']).toSet(),
    );
    expect(mappings, contains('cardTemplateInsertField'));
    for (final key in ['profileNameTooLongError', 'browserPreviewProgress']) {
      final mapping = mappings[key] as Map<String, dynamic>;
      expect(mapping['evidence'], contains('explicit manual mapping'));
      expect(mapping['placeholderOrder'], isNotEmpty);
      expect(mapping['manualReason'], isNotEmpty);
    }
    for (final entry in {'day': 'one', 'days': 'other'}.entries) {
      final mapping = mappings[entry.key] as Map<String, dynamic>;
      expect(mapping['sourceType'], 'plural');
      expect(mapping['pluralQuantity'], entry.value);
    }
    for (final unit in ['Second', 'Minute', 'Hour', 'Day', 'Month', 'Year']) {
      final singular =
          coreMappings['browserTimespan$unit'] as Map<String, dynamic>;
      final plural =
          coreMappings['browserTimespan${unit}s'] as Map<String, dynamic>;
      expect(singular['selectorQuantity'], 'one');
      expect(plural['selectorPlural'], isTrue);
    }

    for (final mapping in mappings.values.cast<Map<String, dynamic>>()) {
      expect(mapping['sourcePath'], startsWith('values/'));
      expect(mapping['sourceSha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
      if ((mapping['evidence'] as String).contains('explicit manual mapping')) {
        expect(mapping['manualReason'], isNotEmpty);
      }
    }

    for (final localeEntry in locales) {
      final locale = localeEntry['locale'] as String;
      final arbName = localeEntry['arb'] as String;
      final sourceValues = localeEntry['values'] as Map<String, dynamic>;
      final invalidCoreValues =
          localeEntry['invalidCoreValues'] as Map<String, dynamic>;
      for (final reason in invalidCoreValues.values) {
        expect(reason, isNotEmpty, reason: '$locale invalid Core fallback');
      }
      final excludedKeys = localeEntry['excludedKeys'] as Map<String, dynamic>;
      final preservedValues =
          localeEntry['preservedExistingValues'] as Map<String, dynamic>;
      for (final reason in excludedKeys.values) {
        expect(reason, isNotEmpty, reason: '$locale source fallback');
      }
      final arb = jsonDecode(
        File('lib/l10n/$arbName').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(arb['@@locale'], locale, reason: arbName);
      for (final key in invalidCoreValues.keys) {
        expect(sourceValues, isNot(contains(key)), reason: '$key in $locale');
        expect(arb[key]?.toString(), isNot(contains('{ "" }')));
      }
      expect(allMappings.keys.toSet(), containsAll(sourceValues.keys));
      final counts = localeEntry['coverageCounts'] as Map<String, dynamic>;
      expect(counts['mapped'], ownershipCounts['mapped']);
      expect(counts['appOwned'], ownershipCounts['appOwned']);
      expect(counts['missing'], ownershipCounts['missing']);
      expect(
        counts['sourceLocalized'],
        sourceValues.length,
        reason: '$locale localized source value count',
      );

      final parts = locale.split('_');
      final generated = await AppLocalizations.delegate.load(
        Locale(parts.first, parts.length == 2 ? parts.last : null),
      );
      expect(
        generated.cardTemplateInsertField,
        sourceValues['cardTemplateInsertField'] ?? 'Insert field',
        reason: 'generated source-owned string for $locale',
      );
      expect(
        generated.cardTemplateMoveUp,
        'Move up',
        reason: 'Flutter-owned English fallback for $locale',
      );
      expect(
        generated.deckPickerSyncAccount,
        sourceValues['deckPickerSyncAccount'] ?? 'Sync account',
        reason: 'generated source-owned account label for $locale',
      );
      final profileName =
          (sourceValues['profileNameTooLongError'] ??
                  english['profileNameTooLongError'])
              as String;
      expect(
        generated.profileNameTooLongError(12),
        profileName.replaceAll('{limit}', '12'),
        reason: 'generated localized placeholder for $locale',
      );
      final previewProgress =
          (sourceValues['browserPreviewProgress'] ??
                  english['browserPreviewProgress'])
              as String;
      expect(
        generated.browserPreviewProgress(2, 9),
        previewProgress.replaceAll('{current}', '2').replaceAll('{total}', '9'),
        reason: 'generated preview progress placeholders for $locale',
      );
      final oneMinute =
          (sourceValues['browserTimespanMinute'] ??
                  preservedValues['browserTimespanMinute']?['value'] ??
                  english['browserTimespanMinute'])
              as String;
      expect(
        generated.browserTimespanMinute('1'),
        oneMinute.replaceAll('{amount}', '1'),
      );
      final manyMinutes =
          (sourceValues['browserTimespanMinutes'] ??
                  preservedValues['browserTimespanMinutes']?['value'] ??
                  english['browserTimespanMinutes'])
              as String;
      expectLocalizedArguments('browserTimespanMinutes', locale, manyMinutes);
      expect(generated.browserTimespanMinutes(5, '5'), isNotEmpty);
      expect(
        generated.browserTimespanMinutes(5, '5'),
        isNot(contains('{amount}')),
      );
      expect(generated.day, sourceValues['day'] ?? english['day']);
      expect(generated.days, sourceValues['days'] ?? english['days']);

      for (final key in mappings.keys) {
        if (excludedKeys.containsKey(key)) {
          expect(sourceValues, isNot(contains(key)), reason: '$key in $locale');
        }
        final expected = (sourceValues[key] ?? english[key]) as String;
        final englishValue = english[key] as String;
        expectLocalizedArguments(key, locale, expected);
        if (locale == 'en' || expected != englishValue) {
          expect(arb[key], expected, reason: '$key in $locale');
        } else if (arb.containsKey(key)) {
          final prior = preservedValues[key] as Map<String, dynamic>?;
          if (arb[key] == englishValue) {
            expect(prior, isNull, reason: '$key English fallback in $locale');
          } else {
            expect(
              prior?['value'],
              arb[key],
              reason: '$key preserved in $locale',
            );
            expect(prior?['reason'], isNotEmpty);
          }
        }
      }
      for (final key in coreMappings.keys) {
        if (excludedKeys.containsKey(key)) {
          expect(sourceValues, isNot(contains(key)), reason: '$key in $locale');
        }
        final expected = (sourceValues[key] ?? english[key]) as String;
        final englishValue = english[key] as String;
        expectLocalizedArguments(key, locale, expected);
        if (locale == 'en' || expected != englishValue) {
          expect(arb[key], expected, reason: '$key in $locale');
        } else if (arb.containsKey(key)) {
          final prior = preservedValues[key] as Map<String, dynamic>?;
          if (arb[key] == englishValue) {
            expect(prior, isNull, reason: '$key English fallback in $locale');
          } else {
            expect(
              prior?['value'],
              arb[key],
              reason: '$key preserved in $locale',
            );
            expect(prior?['reason'], isNotEmpty);
          }
        }
      }
      for (final key in preservedValues.keys) {
        expect(
          arb[key],
          preservedValues[key]['value'],
          reason: '$key in $locale',
        );
      }
    }

    final polishDurationStrings = await AppLocalizations.delegate.load(
      const Locale('pl'),
    );
    expect(polishDurationStrings.browserTimespanMinutes(2, '2'), '2 minuty');
    expect(polishDurationStrings.browserTimespanMinutes(5, '5'), '5 minut');

    final unresolved = (manifest['unresolvedAppKeys'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final existingSourceOwned =
        manifest['existingSourceOwnedKeys'] as Map<String, dynamic>;
    final knownFlutterOwned =
        manifest['knownFlutterOwnedKeys'] as Map<String, dynamic>;
    final unused = manifest['unusedAppKeys'] as Map<String, dynamic>;
    expect(
      allMappings.length +
          existingSourceOwned.length +
          knownFlutterOwned.length +
          unused.length +
          unresolved.length,
      manifest['appKeyCount'],
    );
    for (final evidence
        in existingSourceOwned.values.cast<Map<String, dynamic>>()) {
      expect(evidence['project'], 'AnkiDroid 2.25.3');
      expect(evidence['manifest'], endsWith('_localization_manifest.json'));
      expect(evidence['mapping'], isA<Map<String, dynamic>>());
    }
    for (final evidence
        in knownFlutterOwned.values.cast<Map<String, dynamic>>()) {
      expect(evidence['project'], 'Flutter-owned');
      expect(evidence['reason'], isNotEmpty);
    }
    const reviewedCardInfoOwned = {
      'cardInfoLoadFailed',
      'cardInfoNotFound',
      'cardInfoTemplate',
      'cardInfoType',
      'cardInfoQueue',
      'cardInfoDue',
      'cardInfoNoteSection',
      'cardInfoField',
      'cardInfoReviewHistory',
      'cardInfoNoReviewHistory',
    };
    for (final key in reviewedCardInfoOwned) {
      expect(
        knownFlutterOwned[key]?['manifest'],
        contains('card_info_screen.dart'),
      );
      final reason = knownFlutterOwned[key]?['reason'] as String? ?? '';
      expect(reason, contains('card_info_screen.dart'));
      expect(reason, contains('Core'));
    }
    expect(
      knownFlutterOwned['databaseCheckNewCardsFixed']?['reason'],
      allOf(
        contains('database_check.dart'),
        contains('database-check-new-card-high-due'),
      ),
    );
    expect(
      knownFlutterOwned['databaseCheckNewCardsFixed']?['manifest'],
      contains('database_check.dart'),
    );
    const reviewedDatabaseCheckOwned = {
      'databaseCheckStageOptimize',
      'databaseCheckNotesProgress',
      'databaseCheckFailed',
      'databaseCheckNoteTagsFixed',
      'databaseCheckFutureNoteModificationTimesFixed',
      'databaseCheckNextPositionFixed',
      'databaseCheckMissingCardsRegenerated',
    };
    for (final key in reviewedDatabaseCheckOwned) {
      final reason = knownFlutterOwned[key]?['reason'] as String? ?? '';
      expect(reason, contains('database_check.dart'));
      expect(reason, contains('Core'));
    }
    expect(
      unresolved.any(
        (entry) => entry['key'] == 'databaseCheckNotetypesRecovered',
      ),
      isFalse,
      reason: 'The count-only Flutter repair is documented as app-owned because Core provides a different recovery summary.',
    );
    expect(
      knownFlutterOwned['databaseCheckNotetypesRecovered']?['reason'],
      allOf(
        contains('database_check.dart'),
        contains('database-check-notetypes-recovered'),
      ),
    );
    const reviewedNoteEditorOwned = {
      'noteEditorLoadError',
      'noteEditorSaveError',
      'noteEditorCommittedRetryError',
      'noteEditorAddBasicType',
      'noteEditorAddClozeType',
      'noteEditorAddImageOcclusionType',
      'noteEditorRemoveCurrentType',
      'noteEditorRestoreCurrentType',
      'noteEditorTagName',
      'noteEditorEmptyTag',
      'noteEditorDeckLoadError',
      'noteEditorNoDecks',
      'noteEditorNoDeckMatches',
      'noteEditorValidationError',
      'noteEditorMissingCloze',
      'noteEditorAddedCards',
    };
    for (final key in reviewedNoteEditorOwned) {
      final reason = knownFlutterOwned[key]?['reason'] as String? ?? '';
      expect(reason, isNotEmpty);
      expect(reason, contains('Core'));
    }
    expect(
      knownFlutterOwned['noteEditorMissingCloze']?['reason'],
      allOf(contains('Proceed?'), contains('validation error')),
    );
    const reviewedBrowserInteractionOwned = {
      'browserApply',
      'browserHistoryFiltered',
      'browserSelectedDeck',
      'browserCollectionAction',
      'browserCollectionOperationCompleted',
      'browserUndoNoteEdit',
    };
    for (final key in reviewedBrowserInteractionOwned) {
      final reason = knownFlutterOwned[key]?['reason'] as String? ?? '';
      expect(reason, contains('card_browser_screen.dart'));
      expect(reason, contains('Core'));
    }
    expect(
      unresolved.any((entry) => entry['key'] == 'browserBulkActionCompleted'),
      isFalse,
      reason: 'An entry with no production call site is tracked as unused, not as a user-facing unresolved key.',
    );
    const reviewedDeckOptionsOwned = {
      'deckOptionsDeckLimitOverrides',
      'deckOptionsIgnoreBeforeDateHint',
      'deckOptionsClearIgnoreBeforeDate',
      'deckOptionsMaximumAnswerSecondsInvalid',
      'deckOptionsRelearningStepsInvalid',
      'deckOptionsNewCardOrderUnknown',
      'deckOptionsEasyDaysDescription',
      'deckOptionsFsrsParamSearch',
      'deckOptionsFsrsDesiredRetentionInvalid',
      'deckOptionsFsrsParametersHint',
      'deckOptionsFsrsUnlockParameters',
      'deckOptionsFsrsRelockParameters',
      'deckOptionsFsrsInvalidLength',
      'deckOptionsInvalid',
      'deckOptionsDiscardMessage',
      'deckOptionsUnknownDisplayOrder',
      'deckOptionsHistoricalRetentionInvalid',
      'deckOptionsTodayLimitsNotSaved',
      'deckOptionsSaved',
      'deckOptionsSaveFailed',
      'deckOptionsFsrsOptimizeFailed',
      'deckOptionsFsrsOptimized',
      'deckOptionsFsrsOptimizationCancelled',
      'deckOptionsFsrsOptimizationCancelling',
      'deckOptionsFsrsOptimizationProgressLabel',
      'deckOptionsFsrsCheckingImprovement',
      'deckOptionsFsrsComputeFailed',
      'deckOptionsFsrsComputeCancelled',
      'deckOptionsFsrsComputeCancelling',
      'deckOptionsFsrsComputeProgressLabel',
      'deckOptionsFsrsParametersUnsaved',
      'deckOptionsFsrsHealthCheckCollectionWide',
      'deckOptionsFsrsHealthCheckSaveFailed',
      'deckOptionsFsrsLegacyCancelling',
      'deckOptionsFsrsLegacyCancelled',
      'deckOptionsFsrsLegacyProgressLabel',
      'deckOptionsFsrsLegacyFailed',
      'deckOptionsFsrsLegacyResult',
      'deckOptionsSavedButFsrsReloadFailed',
    };
    for (final key in reviewedDeckOptionsOwned) {
      final reason = knownFlutterOwned[key]?['reason'] as String? ?? '';
      expect(
        reason,
        anyOf(
          contains('deck_options_editor.dart'),
          contains('deck_picker_screen.dart'),
        ),
      );
      expect(reason, contains('Core'));
    }
    const reviewedFlutterOwned = {
      'fsrsSimulatorWorkloadTitle',
      'fsrsSimulatorCompare',
      'fsrsSimulatorSingleMode',
      'fsrsSimulatorWorkloadMode',
      'fsrsSimulatorDay',
      'fsrsSimulatorRunning',
      'fsrsSimulatorFailed',
      'fsrsSimulatorRetentionError',
      'fsrsSimulatorReviews',
      'fsrsSimulatorChartDescription',
      'fsrsSimulatorResults',
      'fsrsSimulatorBaseline',
      'fsrsSimulatorUnsavedTitle',
      'fsrsSimulatorUnsavedMessage',
      'fsrsSimulatorContinue',
      'fsrsSimulatorUseOptions',
      'fsrsSimulatorWorkloadReviewLimitInfo',
      'fsrsSimulatorCurrentRetention',
    };
    for (final key in reviewedFlutterOwned) {
      expect(
        knownFlutterOwned[key]?['reason'],
        contains('fsrs_simulator_dialog.dart'),
      );
      expect(knownFlutterOwned[key]?['reason'], contains('deck-config.ftl'));
    }
    const advancedSearchOwned = {
      'browserAdvancedFieldSearch',
      'browserAdvancedSearchType',
      'browserAdvancedSearchField',
      'browserAdvancedSearchText',
      'browserAdvancedSearchInsert',
      'browserAdvancedSearchNamedField',
      'browserAdvancedSearchExactField',
      'browserAdvancedSearchEmptyField',
      'browserAdvancedSearchNonEmptyField',
      'browserAdvancedSearchEitherEmptyField',
    };
    for (final key in advancedSearchOwned) {
      final reason = knownFlutterOwned[key]?['reason'] as String? ?? '';
      expect(reason, contains('card_browser_screen.dart'));
      expect(reason, contains('07-cardbrowser.xml'));
      expect(reason, contains('search.ftl'));
    }
    const standaloneFlagColors = {
      'browserPreviewFlagRed',
      'browserPreviewFlagOrange',
      'browserPreviewFlagGreen',
      'browserPreviewFlagBlue',
      'browserPreviewFlagPink',
      'browserPreviewFlagTurquoise',
      'browserPreviewFlagPurple',
    };
    for (final key in standaloneFlagColors) {
      final reason = knownFlutterOwned[key]?['reason'] as String? ?? '';
      expect(reason, contains('card_browser_preview_screen.dart'));
      expect(reason, contains('11-arrays.xml'));
      expect(reason, contains('search-invalid-flag-2'));
    }
    for (final key in {
      'browserPreviewTitle',
      'browserPreviewLoadFailed',
      'browserPreviewActionFailed',
    }) {
      final reason = knownFlutterOwned[key]?['reason'] as String? ?? '';
      expect(reason, contains('card_browser_preview_screen.dart'));
      expect(reason, contains('Android'));
      expect(reason, contains('Core'));
    }
    const reviewedBrowserOwned = {
      'browserFilters',
      'browserHistoryEdit',
      'browserHistoryRemove',
      'browserSubmitSavedSearch',
      'browserApplySavedSearch',
      'browserBulkActions',
      'browserLoading',
      'browserLoadFailed',
      'browserActionFailed',
      'browserColumnOptionsForColumn',
      'browserMoveColumnUp',
      'browserMoveColumnDown',
      'browserSelectRow',
      'browserNoSavedSearches',
      'browserNoCards',
      'browserNoNotes',
    };
    for (final key in reviewedBrowserOwned) {
      final reason = knownFlutterOwned[key]?['reason'] as String? ?? '';
      expect(reason, contains('card_browser_screen.dart'));
      expect(reason, contains('Android'));
      expect(reason, contains('Core'));
    }
    for (final key in {'filteredDeckOptions', 'filteredDeckBuildFailed'}) {
      expect(
        knownFlutterOwned[key]?['reason'],
        contains('deck_picker_screen.dart'),
      );
      expect(knownFlutterOwned[key]?['reason'], contains('decks.ftl'));
    }
    const reviewedReminderOwned = {
      'reminderProfileUnavailable',
      'reminderTapReadFailed',
      'reminderProfileOpenFailed',
      'reminderProfileOpenedRestoreFailed',
      'reminderTimePickerHelp',
      'reminderThresholdHelp',
      'reminderThresholdInvalid',
      'reminderSavedScheduled',
      'reminderSavedPermissionDenied',
      'reminderSavedUnsupported',
      'reminderSavedDisabled',
      'reminderSchedulingFailed',
      'reminderPersistenceFailed',
      'reminderSaveFailed',
      'reminderDeleted',
      'reminderDeleteSchedulingFailed',
      'reminderDeletePersistenceFailed',
      'reminderTogglePermissionDenied',
      'reminderUpdateFailed',
      'reminderPermissionGranted',
      'reminderPermissionDenied',
      'reminderPermissionUnsupported',
      'reviewRemindersLoadFailed',
      'reviewReminderNotificationTitle',
      'reviewReminderNotificationBody',
      'reviewReminderChannelDescription',
      'reviewReminderAvailable',
      'reviewReminderWebUnavailable',
      'reviewReminderLinuxUnavailable',
      'reviewReminderWindowsUnavailable',
      'reviewReminderUnavailable',
      'reviewReminderUnsupportedThreshold',
      'reviewReminderNotificationUnavailable',
      'reviewReminderSchedulingUnavailable',
      'reviewReminderIosUnavailable',
      'reviewReminderMacosUnavailable',
    };
    for (final key in reviewedReminderOwned) {
      final reason = knownFlutterOwned[key]?['reason'] as String? ?? '';
      expect(reason, contains('review_reminder'));
      expect(reason, contains('10-preferences.xml'));
      expect(reason, contains('12-dont-translate.xml'));
      expect(reason, contains('ftl/core'));
    }
    for (final key in unresolved) {
      expect(key['ownership'], 'missing');
      expect(key['reason'], isNotEmpty);
      expect(key['normalizedEnglish'], isNotEmpty);
      expect(key['candidateResources'], isA<List<dynamic>>());
    }
    for (final mapping in coreMappings.values.cast<Map<String, dynamic>>()) {
      expect(mapping['sourcePath'], startsWith('ftl/core/'));
      expect(mapping['sourceSha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(mapping['module'], endsWith('.ftl'));
      expect(mapping['message'], isNotEmpty);
      if ((mapping['evidence'] as String).contains('manual')) {
        expect(mapping['manualReason'], isNotEmpty);
      }
    }
    expect(
      coreMappings['fsrsSimulatorRecommendedRetention']['placeholderMap'],
      {'num': 'retention'},
      reason: 'Core Fluent variables keep the app argument binding',
    );
    const reviewedCoreMessages = {
      'includeDeckConfigs': 'exporting.ftl#exporting-include-deck-configs',
      'includeLegacy': 'exporting.ftl#exporting-support-older-anki-versions',
      'includeDeckName': 'exporting.ftl#exporting-include-deck',
      'includeNotetypeName': 'exporting.ftl#exporting-include-notetype',
      'includeGuid': 'exporting.ftl#exporting-include-guid',
      'deckOptionsBurySiblingsDescription':
          'deck-config.ftl#deck-config-bury-tooltip',
      'deckSecondsToShowQuestion':
          'deck-config.ftl#deck-config-seconds-to-show-question',
      'deckSecondsToShowAnswer':
          'deck-config.ftl#deck-config-seconds-to-show-answer',
      'deckAutoAdvanceShowReminder':
          'deck-config.ftl#deck-config-question-action-show-reminder',
      'cardTemplateQuestion':
          'card-templates.ftl#card-templates-front-template',
      'cardTemplateAnswer': 'card-templates.ftl#card-templates-back-template',
      'cardTemplateCss': 'card-templates.ftl#card-templates-template-styling',
      'deckOptionsNewDeckLimit': 'scheduling.ftl#scheduling-new-cardsday',
      'deckOptionsNewTodayLimit': 'scheduling.ftl#scheduling-new-cardsday',
      'deckOptionsReviewDeckLimit':
          'scheduling.ftl#scheduling-maximum-reviewsday',
      'deckOptionsReviewTodayLimit':
          'scheduling.ftl#scheduling-maximum-reviewsday',
      'deckOptionsFsrsManualEditWarning':
          'deck-config.ftl#deck-config-manual-parameter-edit-warning',
      'deckOptionsFsrsInvalidValues':
          'deck-config.ftl#deck-config-invalid-parameters',
      'deckOptionsFsrsReviewCount': 'statistics.ftl#statistics-reviews',
      'deckOptionsLearningStepsRevert':
          'deck-config.ftl#deck-config-revert-button-tooltip',
      'deckOptionsGraduatingIntervalRevert':
          'deck-config.ftl#deck-config-revert-button-tooltip',
      'deckOptionsBurySiblingsRevert':
          'deck-config.ftl#deck-config-revert-button-tooltip',
      'deckOptionsAudioRevert':
          'deck-config.ftl#deck-config-revert-button-tooltip',
      'deckOptionsTimerRevert':
          'deck-config.ftl#deck-config-revert-button-tooltip',
      'deckOptionsLapseSettingsRevert':
          'deck-config.ftl#deck-config-revert-button-tooltip',
      'deckOptionsAdvancedRevert':
          'deck-config.ftl#deck-config-revert-button-tooltip',
      'databaseCheckProgressTitle': 'database-check.ftl#database-check-title',
      'customStudy': 'actions.ftl#actions-custom-study',
      'customStudyAllCardsRandom':
          'custom-study.ftl#custom-study-all-cards-in-random-order-dont',
      'databaseCheckStageIntegrity':
          'database-check.ftl#database-check-checking-integrity',
      'databaseCheckStageCards':
          'database-check.ftl#database-check-checking-cards',
      'databaseCheckStageNotes':
          'database-check.ftl#database-check-checking-notes',
      'databaseCheckStageHistory':
          'database-check.ftl#database-check-checking-history',
      'databaseCheckRebuilt': 'database-check.ftl#database-check-rebuilt',
      'databaseCheckCorrupt': 'database-check.ftl#database-check-corrupt',
      'databaseCheckCardPropertiesFixed':
          'database-check.ftl#database-check-card-properties',
      'databaseCheckLastReviewTimeFixed':
          'database-check.ftl#database-check-card-last-review-time-empty',
      'databaseCheckCardsWithoutTemplateRemoved':
          'database-check.ftl#database-check-missing-templates',
      'databaseCheckNoteFieldCountsFixed':
          'database-check.ftl#database-check-field-count',
      'databaseCheckOrphanCardsRemoved':
          'database-check.ftl#database-check-card-missing-note',
      'databaseCheckDecksRecovered':
          'database-check.ftl#database-check-missing-decks',
      'databaseCheckDuplicateCardsRemoved':
          'database-check.ftl#database-check-duplicate-card-ords',
      'databaseCheckRevlogFixed':
          'database-check.ftl#database-check-revlog-properties',
      'databaseCheckInvalidUtf8Fixed':
          'database-check.ftl#database-check-notes-with-invalid-utf8',
      'databaseCheckInvalidIdsFixed':
          'database-check.ftl#database-check-fixed-invalid-ids',
      'deckOptionsFsrsProgressReviews':
          'deck-config.ftl#deck-config-percent-of-reviews',
      'deckOptionsFsrsLegacyCancel': 'actions.ftl#actions-cancel',
      'deckOptionsLearningStepsDescription':
          'deck-config.ftl#deck-config-learning-steps-tooltip',
      'deckOptionsFsrsComputeCurrent':
          'deck-config.ftl#deck-config-compute-optimal-weights',
      'deckOptionsFsrsPresetProgress':
          'deck-config.ftl#deck-config-optimizing-preset',
      'deckOptionsHistoricalRetentionDescription':
          'deck-config.ftl#deck-config-historical-retention-tooltip',
      'filteredDeckOrderOldestReviewedFirst':
          'decks.ftl#decks-oldest-seen-first',
      'filteredDeckOrderRandom': 'decks.ftl#decks-random',
      'filteredDeckOrderIntervalsAscending':
          'decks.ftl#decks-increasing-intervals',
      'filteredDeckOrderIntervalsDescending':
          'decks.ftl#decks-decreasing-intervals',
      'filteredDeckOrderLapses': 'decks.ftl#decks-most-lapses',
      'filteredDeckOrderAdded': 'decks.ftl#decks-order-added',
      'filteredDeckOrderReverseAdded': 'decks.ftl#decks-latest-added-first',
      'filteredDeckOrderRetrievabilityAscending':
          'deck-config.ftl#deck-config-sort-order-retrievability-ascending',
      'filteredDeckOrderRetrievabilityDescending':
          'deck-config.ftl#deck-config-sort-order-retrievability-descending',
      'fsrsSimulatorRun': 'deck-config.ftl#deck-config-simulate',
      'fsrsSimulatorEasyDays': 'deck-config.ftl#deck-config-easy-days-title',
      'fsrsSimulatorSmooth': 'deck-config.ftl#deck-config-smooth-graph',
      'fsrsSimulatorSuspendLeeches':
          'deck-config.ftl#deck-config-suspend-leeches',
      'fsrsSimulatorEfficiency':
          'deck-config.ftl#deck-config-fsrs-simulator-radio-efficiency',
      'deckOptionsGoodIntervalAboveEasy':
          'deck-config.ftl#deck-config-good-above-easy',
      'deckOptionsEasyDaysNoNormalWarning':
          'deck-config.ftl#deck-config-easy-days-no-normal-days',
      'deckOptionsEasyDaysRescheduleWarning':
          'deck-config.ftl#deck-config-easy-days-change',
      'deckOptionsEasyDayMonday':
          'deck-config.ftl#deck-config-easy-days-monday',
      'deckOptionsEasyDayTuesday':
          'deck-config.ftl#deck-config-easy-days-tuesday',
      'deckOptionsEasyDayWednesday':
          'deck-config.ftl#deck-config-easy-days-wednesday',
      'deckOptionsEasyDayThursday':
          'deck-config.ftl#deck-config-easy-days-thursday',
      'deckOptionsEasyDayFriday':
          'deck-config.ftl#deck-config-easy-days-friday',
      'deckOptionsEasyDaySaturday':
          'deck-config.ftl#deck-config-easy-days-saturday',
      'deckOptionsEasyDaySunday':
          'deck-config.ftl#deck-config-easy-days-sunday',
      'fsrsReviewOrderIntervalsAscending':
          'deck-config.ftl#deck-config-sort-order-ascending-intervals',
      'fsrsReviewOrderIntervalsDescending':
          'deck-config.ftl#deck-config-sort-order-descending-intervals',
      'fsrsReviewOrderEaseAscending':
          'deck-config.ftl#deck-config-sort-order-ascending-ease',
      'fsrsReviewOrderEaseDescending':
          'deck-config.ftl#deck-config-sort-order-descending-ease',
      'fsrsReviewOrderRetrievabilityAscending':
          'deck-config.ftl#deck-config-sort-order-retrievability-ascending',
      'fsrsReviewOrderRetrievabilityDescending':
          'deck-config.ftl#deck-config-sort-order-retrievability-descending',
      'fsrsReviewOrderRandom': 'deck-config.ftl#deck-config-sort-order-random',
      'fsrsReviewOrderDay':
          'deck-config.ftl#deck-config-sort-order-due-date-then-random',
    };
    for (final entry in reviewedCoreMessages.entries) {
      expect(
        '${coreMappings[entry.key]['module']}#${coreMappings[entry.key]['message']}',
        entry.value,
      );
      expect(coreMappings[entry.key]['manualReason'], isNotEmpty);
    }
    expect(coreMappings['deckOptionsFsrsPresetProgress']['placeholderMap'], {
      'current_count': 'current',
      'total_count': 'total',
    });
    expect(
      coreMappings['databaseCheckInvalidIdsFixed']['selectorPlural'],
      isTrue,
    );
    expect(
      coreMappings['databaseCheckInvalidIdsFixed']['selectorVariable'],
      'count',
    );
    expect(
      coreMappings['databaseCheckInvalidIdsFixed']['argumentVariable'],
      'count',
    );
    final englishStrings = await AppLocalizations.delegate.load(
      const Locale('en'),
    );
    expect(
      englishStrings.databaseCheckCardPropertiesFixed(1),
      'Fixed 1 invalid card property.',
    );
    expect(
      englishStrings.databaseCheckCardPropertiesFixed(2),
      'Fixed 2 invalid card properties.',
    );
    expect(
      englishStrings.databaseCheckInvalidIdsFixed(1),
      'Repaired one object with a future timestamp.',
    );
    expect(
      englishStrings.databaseCheckInvalidIdsFixed(3),
      'Repaired 3 objects with future timestamps.',
    );
    expect(englishStrings.deckOptionsFsrsReviewCount(1), '1 review');
    expect(englishStrings.deckOptionsFsrsReviewCount(3), '3 reviews');
    final polish = await AppLocalizations.delegate.load(const Locale('pl'));
    expect(
      polish.databaseCheckCardPropertiesFixed(2),
      'Naprawiono 2 karty z nieprawidłowymi wartościami.',
    );
    final russian = await AppLocalizations.delegate.load(const Locale('ru'));
    expect(
      russian.databaseCheckCardPropertiesFixed(2),
      'Исправлены 2 карточки с неправильными свойствами.',
    );
    final spanish = await AppLocalizations.delegate.load(const Locale('es'));
    expect(
      spanish.databaseCheckInvalidIdsFixed(3),
      'Se corrigieron 3 objetos con marcas de tiempo en el futuro.',
    );
    const reviewedCardInfoMessages = {
      'cardInfoDeck': 'card-stats-deck-name',
      'cardInfoInterval': 'card-stats-interval',
      'cardInfoLapses': 'card-stats-lapse-count',
    };
    for (final entry in reviewedCardInfoMessages.entries) {
      expect(coreMappings[entry.key]['module'], 'card-stats.ftl');
      expect(coreMappings[entry.key]['message'], entry.value);
      expect(coreMappings[entry.key]['manualReason'], isNotEmpty);
    }
    const reviewedBrowserMessages = {
      'browserAllDecks': 'browsing.ftl#browsing-whole-collection',
      'browserDueFiltered': 'browsing.ftl#browsing-filtered',
      'browserLearning': 'browsing.ftl#browsing-learning',
      'browserPreviewMark': 'browsing.ftl#browsing-toggle-mark',
      'browserPreviewFlag': 'browsing.ftl#browsing-flag',
      'browserPreviewFlagNone': 'browsing.ftl#browsing-no-flag',
      'browserFilterDecks': 'browsing.ftl#browsing-sidebar-decks',
      'browserMode': 'browsing.ftl#browsing-toggle-showing-cards-notes',
      'browserEdit': 'studying.ftl#studying-edit',
      'browserDueNew': 'statistics.ftl#statistics-due-for-new-card',
      'browserCollectionOperationUndo': 'undo.ftl#undo-undo-action',
      'browserFilterNoteTypes': 'browsing.ftl#browsing-sidebar-notetypes',
      'browserFilterCardStates': 'browsing.ftl#browsing-sidebar-card-state',
      'browserFilterFlagNone': 'browsing.ftl#browsing-no-flag',
      'browserFilterCardStateLearning':
          'statistics.ftl#statistics-counts-learning-cards',
      'browserFilterCardStateReview':
          'browsing.ftl#browsing-sidebar-card-state-review',
      'browserFilterCardStateBuried':
          'statistics.ftl#statistics-counts-buried-cards',
      'browserFilterCardStateSuspended': 'browsing.ftl#browsing-suspended',
      'browserColumnSortField': 'browsing.ftl#browsing-sort-field',
      'browserColumnDeck': 'decks.ftl#decks-deck',
      'browserColumnCardType': 'card-stats.ftl#card-stats-card-template',
      'browserColumnCardModified': 'search.ftl#search-card-modified',
      'browserColumnNoteModified': 'search.ftl#search-note-modified',
      'browserColumnNoteType': 'card-stats.ftl#card-stats-note-type',
      'browserColumnEase': 'browsing.ftl#browsing-ease',
      'browserColumnInterval': 'browsing.ftl#browsing-interval',
      'browserColumnLapses': 'scheduling.ftl#scheduling-lapses',
      'browserColumnFsrsDifficulty':
          'card-stats.ftl#card-stats-fsrs-difficulty',
      'browserColumnFsrsRetrievability':
          'card-stats.ftl#card-stats-fsrs-retrievability',
      'browserColumnFsrsStability': 'card-stats.ftl#card-stats-fsrs-stability',
      'browserColumnOriginalPosition':
          'card-stats.ftl#card-stats-new-card-position',
    };
    for (final entry in reviewedBrowserMessages.entries) {
      final parts = entry.value.split('#');
      expect(coreMappings[entry.key]['module'], parts.first);
      expect(coreMappings[entry.key]['message'], parts.last);
      expect(coreMappings[entry.key]['manualReason'], isNotEmpty);
    }
    expect(coreMappings['browserDueNew']['placeholderMap'], {
      'number': 'count',
    });
    expect(coreMappings['browserCollectionOperationUndo']['placeholderMap'], {
      'val': 'action',
    });
    for (final entry in {
      'browserSort': 'card_browser_change_display_order_title',
      'browserSortUseField': 'card_browser_order_subtitle_use_sort_field',
      'browserSortTextAscending': 'card_browser_order_subtitle_text_ascending',
      'browserSortTextDescending':
          'card_browser_order_subtitle_text_descending',
    }.entries) {
      expect(mappings[entry.key]['file'], '07-cardbrowser.xml');
      expect(mappings[entry.key]['resource'], entry.value);
      expect(mappings[entry.key]['manualReason'], isNotEmpty);
    }
    const reviewedPreviewerButtons = {
      'browserPreviewNext': 'previewer_next',
      'browserPreviewPrevious': 'previewer_back',
      'browserPreviewBackSideOnly': 'toggle_backside_only',
    };
    for (final entry in reviewedPreviewerButtons.entries) {
      final mapping = mappings[entry.key] as Map<String, dynamic>;
      expect(mapping['resource'], entry.value);
      expect(mapping['manualReason'], isNotEmpty);
    }
    const reviewedNoteEditorMessages = {
      'noteEditorDeck': 'decks.ftl#decks-deck',
      'noteEditorNoteType': 'notetypes.ftl#notetypes-notetype',
      'noteEditorChooseDeck': 'browsing.ftl#browsing-select-deck',
      'noteEditorFirstFieldEmpty': 'adding.ftl#adding-the-first-field-is-empty',
      'noteEditorImageOcclusionEmpty':
          'notetypes.ftl#notetypes-no-occlusion-created2',
      'noteEditorFieldNotCloze': 'adding.ftl#adding-cloze-outside-cloze-field',
    };
    for (final entry in reviewedNoteEditorMessages.entries) {
      final parts = entry.value.split('#');
      expect(coreMappings[entry.key]['module'], parts.first);
      expect(coreMappings[entry.key]['message'], parts.last);
      expect(coreMappings[entry.key]['manualReason'], isNotEmpty);
    }
    expect(
      mappings['editReminder']['resource'],
      'edit_review_reminder',
      reason: 'the pinned source comment assigns this resource to the edit-title route',
    );
    expect(
      mappings['reviewReminderChannelName']['resource'],
      'review_reminders_do_not_translate',
      reason:
          'the pinned source marks this notification-channel name untranslated',
    );
    expect(manifest['ownershipCounts'], ownershipCounts);
    const previouslyShippedValues = {
      'es': {
        'searchDecks': 'Buscar mazos',
        'createFilteredDeck': 'Crear mazo filtrado',
        'createSubdeck': 'Crear submazo',
        'deckPickerAdd': 'Añadir',
        'deckPickerCancel': 'Cancelar',
      },
      'pt': {
        'createSubdeck': 'Criar sub-baralho',
        'deckPickerAdd': 'Adicionar',
        'deckPickerCancel': 'Cancelar',
      },
      'zh': {'deckPickerCancel': '取消'},
    };
    final preservedGetters = <String, String Function(AppLocalizations)>{
      'searchDecks': (strings) => strings.searchDecks,
      'createFilteredDeck': (strings) => strings.createFilteredDeck,
      'createSubdeck': (strings) => strings.createSubdeck,
      'deckPickerAdd': (strings) => strings.deckPickerAdd,
      'deckPickerCancel': (strings) => strings.deckPickerCancel,
    };
    for (final entry in previouslyShippedValues.entries) {
      final parts = entry.key.split('_');
      final generated = await AppLocalizations.delegate.load(
        Locale(parts.first, parts.length == 2 ? parts.last : null),
      );
      final arb = jsonDecode(
        File('lib/l10n/app_${entry.key}.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final value in entry.value.entries) {
        expect(
          arb[value.key],
          value.value,
          reason: '${value.key} ${entry.key} ARB',
        );
        expect(
          preservedGetters[value.key]!(generated),
          value.value,
          reason: '${value.key} ${entry.key} generated localization',
        );
      }
    }
    // Keeping this count visible makes the unmapped tail explicit in test logs.
    // It is not evidence that the source ownership audit is complete.
    // ignore: avoid_print
    print(
      'Full locale inventory: ${allMappings.length} source mappings, '
      '${existingSourceOwned.length} keys use existing source manifests, '
      '${knownFlutterOwned.length} app-owned keys, '
      '${unresolved.length} source ownership questions remain.',
    );
  });

  test('profile and file flow ownership is grounded in route semantics', () {
    final owned = manifest['knownFlutterOwnedKeys'] as Map<String, dynamic>;
    final unresolved = manifest['unresolvedAppKeys'] as List<dynamic>;
    final unresolvedKeys = unresolved
        .cast<Map<String, dynamic>>()
        .map((value) => value['key'] as String)
        .toSet();

    const routeOwners = {
      'profileLoadFailed': 'startup_shell.dart',
      'profileOperationFailed': 'startup_shell.dart',
      'profileSwitchFailed': 'startup_shell.dart',
      'profileSwitchBlocked': 'startup_shell.dart',
      'welcomeTitle': 'startup_shell.dart',
      'welcomeBody': 'startup_shell.dart',
      'storageSetupFailed': 'startup_shell.dart',
      'startupCheckFailed': 'startup_shell.dart',
      'importUnavailable': 'deck_picker_screen.dart',
      'importComplete': 'deck_picker_screen.dart',
      'importFailed': 'deck_picker_screen.dart',
      'importRetry': 'deck_picker_screen.dart',
      'exportDeliveryFailed': 'text_export_ready_dialog.dart',
      'exportTooLarge': 'deck_picker_screen.dart',
      'exportPendingStoreFull': 'deck_picker_screen.dart',
      'exportShareTooLarge': 'text_export_ready_dialog.dart',
      'exportBinaryShareUnsupported': 'text_export_ready_dialog.dart',
      'cardTemplateDiscardBody': 'card_template_editor_screen.dart',
      'cardTemplateSaveUnavailable': 'card_template_editor_screen.dart',
      'cardTemplateTargetChangedMessage': 'card_template_editor_screen.dart',
      'invalidReminderNotification': 'startup_shell.dart',
      'editReminderAtTime': 'review_reminders_screen.dart',
      'deleteReminderAtTime': 'review_reminders_screen.dart',
      'enableReminderAtTime': 'review_reminders_screen.dart',
      'minimumDueCards': 'review_reminders_screen.dart',
      'retryNotificationPermission': 'review_reminders_screen.dart',
      'allDecksScope': 'review_reminders_screen.dart',
      'deckReminderScope': 'review_reminders_screen.dart',
      'retryNotificationPermissionFailed': 'review_reminders_screen.dart',
      'deckDescriptionSaveFailed': 'deck_description_editor.dart',
      'deckDeletionUndone': 'deck_picker_screen.dart',
      'deckDeletionRedone': 'deck_picker_screen.dart',
      'deckDeletionFlushWarning': 'deck_picker_screen.dart',
      'unburyingDeck': 'deck_picker_screen.dart',
      'deckUnburiedResult': 'deck_picker_screen.dart',
      'deckUnburyUndone': 'deck_picker_screen.dart',
      'deckUnburyRedone': 'deck_picker_screen.dart',
    };
    for (final entry in routeOwners.entries) {
      expect(unresolvedKeys, isNot(contains(entry.key)));
      final reason =
          (owned[entry.key] as Map<String, dynamic>?)?['reason'] as String? ??
          '';
      expect(reason, contains(entry.value), reason: entry.key);
      expect(
        reason,
        contains(RegExp('pinned', caseSensitive: false)),
        reason: entry.key,
      );
    }
  });

  test('collection open failure uses the pinned Android failure resource', () {
    final mappings = manifest['resourceMappings'] as Map<String, dynamic>;
    expect(mappings['collectionOpenFailed'], isA<Map<String, dynamic>>());
    expect(
      (mappings['collectionOpenFailed'] as Map<String, dynamic>)['resource'],
      'open_collection_failed_title',
    );
  });

  test('first-run action uses the pinned Android onboarding action', () {
    final mappings = manifest['resourceMappings'] as Map<String, dynamic>;
    expect(
      (mappings['setupAnki'] as Map<String, dynamic>?)?['resource'],
      'intro_get_started',
    );
  });

  test('card template confirmation and save labels map to Core messages', () {
    final mappings = manifest['coreMessageMappings'] as Map<String, dynamic>;
    expect(
      mappings['cardTemplateSaved'],
      containsPair('module', 'card-templates.ftl'),
    );
    expect(
      mappings['cardTemplateSaved'],
      containsPair('message', 'card-templates-changes-saved'),
    );
    expect(
      mappings['cardTemplateDiscardTitle'],
      containsPair('message', 'card-templates-discard-changes'),
    );
    expect(mappings['discardChanges'], containsPair('module', 'actions.ftl'));
    expect(
      mappings['discardChanges'],
      containsPair('message', 'actions-discard'),
    );
  });

  test('deck and export controls use their pinned Core catalog messages', () {
    final mappings = manifest['coreMessageMappings'] as Map<String, dynamic>;
    const expected = {
      'deckPickerTitle': ('actions.ftl', 'actions-decks'),
      'search': ('actions.ftl', 'actions-search'),
      'closeSearch': ('actions.ftl', 'actions-close'),
      'openDecks': ('actions.ftl', 'actions-decks'),
      'createDeck': ('decks.ftl', 'decks-create-deck'),
      'newDeckName': ('actions.ftl', 'actions-new-name'),
      'cardsSelectedBy': ('decks.ftl', 'decks-cards-selected-by'),
      'createEvenIfEmpty': ('decks.ftl', 'decks_create_even_if_empty'),
      'renameDeck': ('actions.ftl', 'actions-rename-deck'),
      'deleteDeck': ('decks.ftl', 'decks-delete-deck'),
      'unbury': ('actions.ftl', 'actions-unbury-unsuspend'),
      'addCard': ('actions.ftl', 'actions-add-note'),
      'rebuildFilteredDeck': ('actions.ftl', 'actions-rebuild'),
      'deckAutoAdvanceBuryCard': ('studying.ftl', 'studying-bury-card'),
      'orderRandom': ('decks.ftl', 'decks-random'),
      'secondSearch': ('decks.ftl', 'decks-filter-2'),
      'rescheduleCards': (
        'decks.ftl',
        'decks-reschedule-cards-based-on-my-answers',
      ),
      'exportScope': ('actions.ftl', 'actions-decks'),
      'allDecks': ('exporting.ftl', 'exporting-all-decks'),
      'exportCollection': (
        'exporting.ftl',
        'exporting-anki-collection-package',
      ),
      'exportApkg': ('exporting.ftl', 'exporting-anki-deck-package'),
      'exportNotes': ('exporting.ftl', 'exporting-notes-in-plain-text'),
      'exportCards': ('exporting.ftl', 'exporting-cards-in-plain-text'),
      'exportFormat': ('exporting.ftl', 'exporting-export-format'),
      'deckDeletionResult': (
        'browsing.ftl',
        'browsing-cards-deleted-with-deckname',
      ),
      'deckDescriptionDiscardMessage': (
        'card-templates.ftl',
        'card-templates-discard-changes',
      ),
    };
    for (final entry in expected.entries) {
      final mapping = mappings[entry.key] as Map<String, dynamic>?;
      expect(mapping?['module'], entry.value.$1, reason: entry.key);
      expect(mapping?['message'], entry.value.$2, reason: entry.key);
    }
  });

  test('review reminder add actions map to the pinned Android resource', () {
    final mappings = manifest['resourceMappings'] as Map<String, dynamic>;
    for (final key in ['addDeckReminder', 'addAllDecksReminder']) {
      final mapping = mappings[key] as Map<String, dynamic>?;
      expect(mapping?['file'], '10-preferences.xml', reason: key);
      expect(mapping?['resource'], 'add_reminder', reason: key);
    }
  });

  test('deck description edit action maps to its Android source control', () {
    final mappings = manifest['resourceMappings'] as Map<String, dynamic>;
    expect(
      (mappings['editDeckDescription'] as Map<String, dynamic>?)?['resource'],
      'edit_deck_description',
    );
  });

  test(
    'unused ARB entries are distinct from Flutter-owned and missing keys',
    () {
      final unused = manifest['unusedAppKeys'] as Map<String, dynamic>;
      expect(unused.keys.toSet(), {
        'browserBulkActionCompleted',
        'browserBulkActionUndone',
      });
      for (final evidence in unused.values.cast<Map<String, dynamic>>()) {
        expect(evidence['reason'], contains('no production Dart call site'));
        expect(evidence['reason'], contains('browserBulkAction'));
      }
      expect(
        (manifest['ownershipCounts'] as Map<String, dynamic>)['unused'],
        2,
      );
    },
  );

  test('deck deletion preserves Core count and deck-name interpolation', () {
    final mappings = manifest['coreMessageMappings'] as Map<String, dynamic>;
    final mapping = mappings['deckDeletionResult'] as Map<String, dynamic>;
    expect(mapping['selectorPlural'], isTrue);
    expect(mapping['selectorVariable'], 'count');
    expect(mapping['argumentVariable'], 'cardsDeleted');
    expect(mapping['placeholderMap'], {'deck_name': 'deckName'});
  });

  test('custom study availability maps preserve Core count arguments', () {
    final mappings = manifest['coreMessageMappings'] as Map<String, dynamic>;
    for (final entry in const {
      'availableNewCards': 'custom-study-available-new-cards-2',
      'availableReviewCards': 'custom-study-available-review-cards-2',
      'inSubdecks': 'custom-study-available-child-count',
      'reviewAheadDays': 'custom-study-review-ahead-by',
      'forgottenCardsDays': 'custom-study-review-cards-forgotten-in-last',
      'previewNewCardsDays': 'custom-study-preview-new-cards-added-in-the',
      'secondLimit': 'decks-limit-to',
      'statisticsDecks': 'actions-decks',
      'learningCards': 'statistics-counts-learning-cards',
    }.entries) {
      expect(mappings[entry.key]['message'], entry.value, reason: entry.key);
      expect(
        mappings[entry.key]['manualReason'],
        isNotEmpty,
        reason: entry.key,
      );
    }
    expect(english['availableNewCards'], 'Available new cards: {countString}');
    expect(
      english['availableReviewCards'],
      'Available review cards: {countString}',
    );
    expect(english['inSubdecks'], '({count} in subdecks)');
    final resourceMappings =
        manifest['resourceMappings'] as Map<String, dynamic>;
    expect(
      resourceMappings['addSharedDeck']['resource'],
      'menu_get_shared_decks',
    );
  });

  test('all shipped app keys are either source-mapped or explicitly owned', () {
    expect(manifest['appKeyCount'], 1001);
    expect(manifest['unresolvedKeyCount'], 0);
    expect(manifest['completionGate'], 'complete');
    final coreMappings =
        manifest['coreMessageMappings'] as Map<String, dynamic>;
    for (final entry in const {
      'cardInfoAdded': 'card-stats-added',
      'cardInfoFirstReview': 'card-stats-first-review',
      'mediaCheck': 'media-check-window-title',
      'emptyCardsTitle': 'empty-cards-window-title',
      'statisticsSavePdf': 'statistics-save-pdf',
    }.entries) {
      expect(
        coreMappings[entry.key]['message'],
        entry.value,
        reason: entry.key,
      );
      expect(
        coreMappings[entry.key]['manualReason'],
        isNotEmpty,
        reason: entry.key,
      );
    }
    final flutterOwned =
        manifest['knownFlutterOwnedKeys'] as Map<String, dynamic>;
    for (final key in const [
      'statisticsExportPdf',
      'statisticsPdfExportFailed',
    ]) {
      expect(
        flutterOwned[key]['reason'],
        contains('Flutter-only PDF export action/error'),
        reason: key,
      );
    }
    expect(manifest['ownershipCounts'], {
      'mapped': 613,
      'appOwned': 386,
      'unused': 2,
      'missing': 0,
    });
  });
}
