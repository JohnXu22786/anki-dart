/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/media_check_screen.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show GraphPreferences, GraphsResponse;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('switching profiles invalidates an open purge confirmation', (
    tester,
  ) async {
    var deleted = 0;
    _Provider provider(String file) => _Provider(
      () async => MediaCheckResponse(
        missing: [],
        unused: [],
        missingMediaNotes: [],
        haveTrash: true,
        report: file,
        trashNames: [file],
        purge: () async {
          deleted++;
        },
      ),
      local: true,
      writable: true,
    );
    final original = provider('one.png');
    await tester.pumpWidget(_app(original));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Empty media trash').last);
      await tester.pumpAndSettle();
    }
    await tester.pumpWidget(_app(provider('two.png')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empty media trash').last);
    await tester.pumpAndSettle();
    expect(deleted, 0);
    expect(find.text('two.png'), findsOneWidget);
  });

  testWidgets('local purge requires preview and a second confirmation', (
    tester,
  ) async {
    var count = 0;
    final provider = _Provider(
      () async => MediaCheckResponse(
        missing: [],
        unused: [],
        missingMediaNotes: [],
        haveTrash: true,
        report: '',
        trashNames: ['trash.png'],
        purge: () async {
          count++;
        },
      ),
      local: true,
      writable: true,
    );
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    Future<void> tap(String name) async {
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    await tap('Empty media trash');
    expect(find.text('trash.png'), findsOneWidget);
    await tap('Empty media trash');
    await tap('Cancel');
    expect(count, 0);
    for (var i = 0; i < 3; i++) {
      await tap('Empty media trash');
    }
    expect(count, 1);
  });

  testWidgets('failed purge reloads and shows remaining trash names', (
    tester,
  ) async {
    var checks = 0;
    final provider = _Provider(
      () async {
        checks++;
        return MediaCheckResponse(
          missing: [],
          unused: [],
          missingMediaNotes: [],
          haveTrash: true,
          report: '',
          trashNames: checks == 1
              ? ['first.png', 'second.png']
              : ['second.png'],
          purge: () async {
            throw StateError('purge failed');
          },
        );
      },
      local: true,
      writable: true,
    );
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    Future<void> tap(String name) async {
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    await tap('Empty media trash');
    await tap('Empty media trash');
    await tester.tap(find.text('Empty media trash').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(checks, 2);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empty media trash').last);
    await tester.pumpAndSettle();
    expect(find.text('second.png'), findsOneWidget);
    expect(find.text('first.png'), findsNothing);
  });
  for (final width in [320.0, 1100.0]) {
    testWidgets('read only media report at $width', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final long = '{{${'field' * 30}}}';
      for (final items in [
        <String>[],
        [long],
      ]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _app(
            _Provider(
              () async => MediaCheckResponse(
                missing: [],
                unused: ['x'],
                missingMediaNotes: [],
                haveTrash: false,
                report: '',
                uncertain: items,
              ),
              local: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(items.isEmpty ? 'No unresolved media references.' : long),
          findsOneWidget,
        );
        expect(find.text('Move unused files to trash'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });
  }
  testWidgets('shows loading, missing and unused media from the provider', (
    tester,
  ) async {
    final pending = Completer<MediaCheckResponse>();
    final provider = _Provider(() => pending.future);
    await tester.pumpWidget(_app(provider));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(
      const MediaCheckResponse(
        missing: ['missing.png'],
        unused: ['unused.mp3'],
        missingMediaNotes: [1],
        haveTrash: true,
        report: 'Missing files: 1\nMissing: <b>template.html</b>',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('missing.png'), findsOneWidget);
    expect(find.text('unused.mp3'), findsOneWidget);
    expect(
      find.text('Missing files: 1\nMissing: <b>template.html</b>'),
      findsOneWidget,
    );
    expect(find.text('Deleted media is in the trash.'), findsOneWidget);
    expect(find.text('Move unused files to trash'), findsOneWidget);
    expect(find.text('Restore media trash'), findsOneWidget);
    expect(find.text('Empty media trash'), findsOneWidget);
  });

  testWidgets('does not expose trash actions when Core reports no trash', (
    tester,
  ) async {
    final provider = _Provider(
      () async => const MediaCheckResponse(
        missing: [],
        unused: [],
        missingMediaNotes: [],
        haveTrash: false,
        report: '',
      ),
    );
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    expect(find.text('Restore media trash'), findsNothing);
    expect(find.text('Empty media trash'), findsNothing);
  });

  testWidgets('retries a failed Media Check request', (tester) async {
    var calls = 0;
    final provider = _Provider(() async {
      calls++;
      if (calls == 1) throw StateError('Core request failed');
      return const MediaCheckResponse(
        missing: ['missing.png'],
        unused: [],
        missingMediaNotes: [],
        haveTrash: false,
        report: '',
      );
    });
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    expect(find.text('Media Check could not be loaded.'), findsOneWidget);
    await tester.tap(find.text('Check again'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('missing.png'), findsOneWidget);
  });

  testWidgets('tags notes reported by Core as having missing media', (
    tester,
  ) async {
    final provider = _Provider(
      () async => const MediaCheckResponse(
        missing: ['missing.png'],
        unused: [],
        missingMediaNotes: [11, 12],
        haveTrash: false,
        report: '',
      ),
      taggedCount: 2,
    );
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tag notes with missing media'));
    await tester.pumpAndSettle();

    expect(provider.taggedNotes, [11, 12]);
    expect(provider.taggedTag, 'missing-media');
    expect(
      find.text('Tagged 2 notes with the missing media tag.'),
      findsOneWidget,
    );
  });

  testWidgets('uses the active locale Core missing-media tag', (tester) async {
    final provider = _Provider(
      () async => const MediaCheckResponse(
        missing: [],
        unused: [],
        missingMediaNotes: [7],
        haveTrash: false,
        report: '',
      ),
    );
    await tester.pumpWidget(_app(provider, locale: const Locale('fr')));
    await tester.pumpAndSettle();

    await tester.tap(find.text(_mediaCheckTagMissing(tester)));
    await tester.pumpAndSettle();

    expect(provider.taggedTag, 'média-manquant');
  });

  testWidgets('keeps localized Core missing-media tags whitespace-free', (
    tester,
  ) async {
    const tags = {
      'fa': 'رسانه-از-دست-رفته',
      'he': 'מדיה-חסרה',
      'ko': '찾을-수-없는-미디어',
      'ug': 'يوقالغان-ۋاسىتە',
      'uk': 'без-медіа',
    };
    for (final entry in tags.entries) {
      final provider = _Provider(
        () async => const MediaCheckResponse(
          missing: [],
          unused: [],
          missingMediaNotes: [8],
          haveTrash: false,
          report: '',
        ),
      );
      await tester.pumpWidget(_app(provider, locale: Locale(entry.key)));
      await tester.pumpAndSettle();

      await tester.tap(find.text(_mediaCheckTagMissing(tester)));
      await tester.pumpAndSettle();

      expect(provider.taggedTag, entry.value, reason: entry.key);
      expect(provider.taggedTag!.contains(RegExp(r'\s')), isFalse);
    }
  });

  testWidgets('reports unsupported collection services explicitly', (
    tester,
  ) async {
    final provider = _Provider(() => Future.error(UnsupportedError('no Core')));
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Use Anki on desktop or mobile'),
      findsOneWidget,
    );
    expect(find.text('Check again'), findsNothing);
  });
}

Widget _app(StatisticsMediaProvider provider, {Locale? locale}) => MaterialApp(
  locale: locale,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: MediaCheckScreen(provider: provider),
);

String _mediaCheckTagMissing(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(Scaffold).first))!
        .mediaCheckTagMissing;

final class _Provider implements StatisticsMediaProvider {
  _Provider(
    this.load, {
    this.taggedCount = 0,
    this.local = false,
    this.writable = false,
  });
  final Future<MediaCheckResponse> Function() load;
  final int taggedCount;
  final bool local, writable;
  List<int> taggedNotes = [];
  String? taggedTag;
  @override
  bool get isCoreStatisticsAvailable => !local;

  @override
  bool get isLocalStatisticsAvailable => true;

  @override
  bool get canModifyMedia => !local || writable;
  @override
  Future<MediaCheckResponse> checkMedia() => load();
  @override
  Future<GraphsResponse> loadStatisticsReport({
    String search = '',
    int days = 31,
  }) => throw UnimplementedError();
  @override
  Future<GraphPreferences> loadGraphPreferences() async => GraphPreferences();
  @override
  Future<void> saveGraphPreferences(GraphPreferences preferences) async {}
  @override
  Future<void> trashUnusedMedia(List<String> filenames) async {}
  @override
  Future<int> tagMissingMediaNotes(
    List<int> noteIds, {
    required String tag,
  }) async {
    taggedNotes = noteIds;
    taggedTag = tag;
    return taggedCount;
  }

  @override
  Future<void> emptyMediaTrash() async {}
  @override
  Future<void> restoreMediaTrash() async {}
}
