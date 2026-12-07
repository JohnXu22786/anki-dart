// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:convert';
import 'dart:io';

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = jsonDecode(
    File('test/data/note_editor_localization_manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final sourceLocales = {
    for (final item in manifest['locales'] as List<dynamic>)
      (item as Map<String, dynamic>)['locale'] as String: item,
  };
  final getters = <String, String Function(AppLocalizations)>{
    'noteEditorTitle': (s) => s.noteEditorTitle,
    'noteEditorAddTitle': (s) => s.noteEditorAddTitle,
    'noteEditorSaving': (s) => s.noteEditorSaving,
    'noteEditorSaved': (s) => s.noteEditorSaved,
    'noteEditorTags': (s) => s.noteEditorTags,
    'noteEditorEditTags': (s) => s.noteEditorEditTags,
    'noteEditorAddTag': (s) => s.noteEditorAddTag,
    'noteEditorDuplicateTag': (s) => s.noteEditorDuplicateTag,
    'noteEditorFilterTags': (s) => s.noteEditorFilterTags,
    'noteEditorFilterDecks': (s) => s.noteEditorFilterDecks,
    'noteEditorFirstFieldEmpty': (s) => s.noteEditorFirstFieldEmpty,
    'noteEditorImageOcclusionEmpty': (s) => s.noteEditorImageOcclusionEmpty,
    'noteEditorMissingCloze': (s) => s.noteEditorMissingCloze,
    'noteEditorNoteTypeNotCloze': (s) => s.noteEditorNoteTypeNotCloze,
    'noteEditorFieldNotCloze': (s) => s.noteEditorFieldNotCloze,
    'noteEditorSave': (s) => s.noteEditorSave,
    'noteEditorCancel': (s) => s.noteEditorCancel,
    'noteEditorAdd': (s) => s.noteEditorAdd,
    'noteEditorDone': (s) => s.noteEditorDone,
  };

  test('every supported locale matches the pinned source extraction', () async {
    expect(manifest['source'], 'AnkiDroid 2.25.3');
    expect(
      manifest['commit'],
      'd9bf072f814a0c37d30a694192593b31ff2df875',
    );
    for (final source in (manifest['englishSourceFiles'] as Map<String, dynamic>)
        .values
        .cast<Map<String, dynamic>>()) {
      expect(source['path'], startsWith('values/'));
      expect(source['sha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
    }
    for (final source in (manifest['coreSourceFiles'] as Map<String, dynamic>)
        .values
        .cast<Map<String, dynamic>>()) {
      expect(source['path'], startsWith('ftl/core/'));
      expect(source['sha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
    }
    final localeEntries = sourceLocales;
    for (final entry in {
      'fil': 'values-fil',
      'tl': 'values-tgl',
      'id': 'values-ind',
      'he': 'values-iw',
      'es_AR': 'values-es-rAR',
      'es_ES': 'values-es-rES',
      'pt_BR': 'values-pt-rBR',
      'pt_PT': 'values-pt-rPT',
      'zh_CN': 'values-zh-rCN',
      'zh_TW': 'values-zh-rTW',
      'zh': 'values-zh',
    }.entries) {
      expect(
        (localeEntries[entry.key] as Map<String, dynamic>)['sourceQualifier'],
        entry.value,
        reason: 'Do not substitute a related or regional source language',
      );
    }
    expect(
      AppLocalizations.supportedLocales.map((locale) => locale.toString()).toSet(),
      sourceLocales.keys.toSet(),
    );

    final english = await AppLocalizations.delegate.load(const Locale('en'));
    for (final locale in AppLocalizations.supportedLocales) {
      final localeKey = locale.toString();
      final entry = sourceLocales[localeKey] as Map<String, dynamic>;
      final strings = await AppLocalizations.delegate.load(locale);
      final translated = entry['values'] as Map<String, dynamic>;
      for (final key in getters.keys) {
        final expected = translated[key] ?? englishValue(english, key);
        expect(
          getters[key]!(strings),
          expected,
          reason: '$key for $locale must match source extraction or English fallback',
        );
        final sourceMapping = (manifest['resourceMappings']
            as Map<String, dynamic>)[key] as Map<String, dynamic>;
        if (sourceMapping['project'] == 'AnkiDroid 2.25.3') {
          expect(getters[key]!(strings), isNot(contains(r"\'")));
          expect(getters[key]!(strings), isNot(contains(r'\"')));
        }
      }
      final sourceFiles = entry['sourceFiles'] as Map<String, dynamic>;
      for (final file in sourceFiles.values.cast<Map<String, dynamic>>()) {
        expect(file['path'], startsWith(entry['sourceQualifier']));
        expect(file['sha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
      }
      for (final fallback in entry['fallbacks'] as List<dynamic>) {
        final item = fallback as Map<String, dynamic>;
        expect(translated, isNot(contains(item['key'])));
        expect(item['reason'], isNotEmpty);
      }
    }

    final mapped = (manifest['resourceMappings'] as Map<String, dynamic>).keys;
    final screenKeys = (manifest['screenKeys'] as List<dynamic>).cast<String>();
    final unmapped = (manifest['unmappedScreenKeys'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map((entry) => entry['key'] as String)
        .toSet();
    expect(unmapped, screenKeys.toSet().difference(mapped.toSet()));

    final catalan = await AppLocalizations.delegate.load(const Locale('ca'));
    final polish = await AppLocalizations.delegate.load(const Locale('pl'));
    final afrikaans = await AppLocalizations.delegate.load(const Locale('af'));
    final sardinian = await AppLocalizations.delegate.load(const Locale('sc'));
    expect(catalan.noteEditorSaving, "S'està desant la nota");
    expect(
      polish.noteEditorNoteTypeNotCloze,
      'Luki do wypełnienia będą działały tylko w notatce typu "Luka"',
    );
    expect(
      afrikaans.noteEditorNoteTypeNotCloze,
      "Cloze-verwydering sal slegs op 'n cloze-nota-tipe werk",
    );
    expect(sardinian.noteEditorAddTag, "Annanghe un'eticheta");
  });
}

String englishValue(AppLocalizations strings, String key) => switch (key) {
  'noteEditorTitle' => strings.noteEditorTitle,
  'noteEditorAddTitle' => strings.noteEditorAddTitle,
  'noteEditorSaving' => strings.noteEditorSaving,
  'noteEditorSaved' => strings.noteEditorSaved,
  'noteEditorTags' => strings.noteEditorTags,
  'noteEditorEditTags' => strings.noteEditorEditTags,
  'noteEditorAddTag' => strings.noteEditorAddTag,
  'noteEditorDuplicateTag' => strings.noteEditorDuplicateTag,
  'noteEditorFilterTags' => strings.noteEditorFilterTags,
  'noteEditorFilterDecks' => strings.noteEditorFilterDecks,
  'noteEditorFirstFieldEmpty' => strings.noteEditorFirstFieldEmpty,
  'noteEditorImageOcclusionEmpty' => strings.noteEditorImageOcclusionEmpty,
  'noteEditorMissingCloze' => strings.noteEditorMissingCloze,
  'noteEditorNoteTypeNotCloze' => strings.noteEditorNoteTypeNotCloze,
  'noteEditorFieldNotCloze' => strings.noteEditorFieldNotCloze,
  'noteEditorSave' => strings.noteEditorSave,
  'noteEditorCancel' => strings.noteEditorCancel,
  'noteEditorAdd' => strings.noteEditorAdd,
  'noteEditorDone' => strings.noteEditorDone,
  _ => throw ArgumentError.value(key, 'key', 'Unknown Note Editor string'),
};
