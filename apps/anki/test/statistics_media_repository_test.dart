/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_stub.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_protocol/anki/generic.pb.dart' show Empty;
import 'package:anki_backend_protocol/anki/media.pb.dart'
    show CheckMediaResponse, TrashMediaFilesRequest;
import 'package:anki_backend_protocol/anki/collection.pb.dart'
    show OpChangesWithCount;
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphPreferences,
        GraphPreferences_Weekday,
        GraphsRequest,
        GraphsResponse,
        GraphsResponse_Today,
        GraphsResponse_CardCounts,
        GraphsResponse_CardCounts_Counts;
import 'package:anki_backend_protocol/anki/tags.pb.dart'
    show NoteIdsAndTagsRequest;
import 'package:fixnum/fixnum.dart';
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('field-based media resolve without relaxing dynamic protection', () {
    const raw = '<img src="prefix-{{Front}}.png">[sound:{{Back}}]';
    expect(expandMediaFields(
      '{{#Front}}[sound:{{Front}}.mp3]{{/Front}}', {'Front': ''},
    ), isEmpty);
    final mixed = expandMediaFields(
      '[sound:{{Front}}.mp3]{{#Back}}{{^Front}}[video:{{Back}}]{{/Front}}{{/Back}}',
      {'Front': 'cat', 'Back': 'dog'},
    );
    expect(mixed, contains('[sound:cat.mp3]'));
    expect(mixed, isNot(contains('[video:dog]')));
    final extra = expandMediaFields(raw, {'Front': 'cat', 'Back': 'voice.mp3'});
    final report = localMediaCheckResponse(
      [extra], ['prefix-cat.png', 'extra.png'],
      templates: [('Card', raw)], moveSelected: (_) async {},
    );
    expect(report.missing, contains('voice.mp3'));
    expect(report.unused, isNot(contains('prefix-cat.png')));
    expect(report.uncertain, isNotEmpty);
    expect(expandMediaFields(raw, {'Front': '<script>'}), contains('{{Front}}'));
  });

  test('conditional report accepts only complete understood ordinary atoms', () {
    const img = '{{#Back}}<img src="cover-{{Front}}.png">{{/Back}}';
    const snd = '{{^Back}}[sound:clip-{{Front}}.mp3]{{/Back}}';
    expect(expandConditionalMediaFields(img + snd, {
      'Front': 'shown', 'Back': 'Yes',
    }), '<img src="cover-shown.png">');
    expect(expandConditionalMediaFields(img + snd, {
      'Front': 'quiet', 'Back': '<div><br></div>',
    }), '[sound:clip-quiet.mp3]');
    expect(expandConditionalMediaFields(img + snd, {
      'Front': 'quiet', 'Back': '&nbsp;',
    }), '<img src="cover-quiet.png">');
    for (final unsupported in [
      '{{^Back}}{{ #Unknown }}[sound:other-{{Front}}.mp3]{{/Unknown}}{{/Back}}',
      '{{^Back}}{{text:Back}}{{/Back}}',
      '{{^Back}}{{=<% %>=}}{{/Back}}',
      '{{#Back}}[sound:incomplete-{{Front}}.mp3]',
      '<!-- [sound:outside-{{Front}}.mp3] -->',
    ]) {
      expect(expandConditionalMediaFields(img + unsupported, {
        'Front': 'shown', 'Back': 'Yes',
      }), isEmpty, reason: unsupported);
    }
    expect(expandConditionalMediaFields(snd, {
      'Front': 'track]different', 'Back': '',
    }), isEmpty);
    expect(expandConditionalMediaFields(
      '{{#Back}}{{^Back}}[sound:never-{{Front}}.mp3]{{/Back}}{{/Back}}',
      {'Front': 'shown', 'Back': 'Yes'},
    ), isEmpty);
  });

  test('earlier emitted substitutions cannot hide later media in markup', () {
    const later = '{{#Back}}<img src="cover-{{Front}}.png">{{/Back}}';
    const opener = '{{#Back}}<img src="{{Wrapper}}">{{/Back}}';
    final unsafe = {'Front': 'bird', 'Back': 'yes', 'Wrapper': '<!--'};
    expect(expandConditionalMediaFields('{{Wrapper}}' + later, unsafe), isEmpty);
    expect(expandConditionalMediaFields(opener + later, {
      ...unsafe, 'Wrapper': '"><!--',
    }), isEmpty);
    expect(expandConditionalMediaFields('{{Wrapper}}' + later, {
      ...unsafe, 'Wrapper': 'plain text',
    }), '<img src="cover-bird.png">');
    expect(expandConditionalMediaFields(
      '{{^Back}}{{Wrapper}}{{/Back}}' + later, unsafe,
    ), '<img src="cover-bird.png">');
  });

  test('Core report availability follows collection ownership', () async {
    final sqliteRuntime = CollectionRuntime(
      locationForProfile: (_) async => '/tmp/sqlite-collection.anki2',
      createDriverForProfile: (_) async =>
          throw StateError('No collection driver is needed by this check.'),
    );
    expect(
      CollectionStatisticsMediaProvider(sqliteRuntime)
          .isCoreStatisticsAvailable,
      isFalse,
    );

    final coreRepository = await _repository(
      _FakeCoreBackend((_, _, _) => Uint8List(0)),
    );
    expect(coreRepository.isCoreStatisticsAvailable, isTrue);
  });

  test('statistics graph preferences map Core settings RPCs', () async {
    final backend = _FakeCoreBackend((serviceId, methodId, request) {
      expect(serviceId, 43);
      if (methodId == 3) {
        expect(request, Empty().writeToBuffer());
        return GraphPreferences(
          calendarFirstDayOfWeek: GraphPreferences_Weekday.MONDAY,
          cardCountsSeparateInactive: true,
          browserLinksSupported: true,
          futureDueShowBacklog: true,
        ).writeToBuffer();
      }
      expect(methodId, 4);
      return Empty().writeToBuffer();
    });
    final repository = await _repository(backend);

    final preferences = await repository.loadGraphPreferences();
    await repository.saveGraphPreferences(preferences);

    expect(preferences.calendarFirstDayOfWeek, GraphPreferences_Weekday.MONDAY);
    expect(preferences.cardCountsSeparateInactive, isTrue);
    expect(preferences.futureDueShowBacklog, isTrue);
    expect(backend.calls.map((call) => call.$2), [3, 4]);
  });

  test(
    'statistics requests pinned Core graphs for the current collection',
    () async {
      final backend = _FakeCoreBackend((serviceId, methodId, request) {
        expect(serviceId, 43);
        expect(methodId, 2);
        final decoded = GraphsRequest.fromBuffer(request);
        expect(decoded.search, 'deck:Default');
        expect(decoded.days, 31);
        return GraphsResponse(
          today: GraphsResponse_Today(answerCount: 5, correctCount: 4),
          cardCounts: GraphsResponse_CardCounts(
            excludingInactive: GraphsResponse_CardCounts_Counts(
              newCards: 3,
              mature: 7,
            ),
          ),
        ).writeToBuffer();
      });
      final repository = await _repository(backend);

      final result = await repository.loadStatisticsReport(
        search: 'deck:Default',
        days: 31,
      );

      expect(result.today.answerCount, 5);
      expect(result.today.correctCount, 4);
      expect(result.cardCounts.excludingInactive.mature, 7);
    },
  );

  test(
    'Media Check maps findings and exposes only Core-backed trash actions',
    () async {
      var checkCalls = 0;
      final backend = _FakeCoreBackend((serviceId, methodId, request) {
        expect(serviceId, methodId == 7 ? 45 : 41);
        switch (methodId) {
          case 0:
            checkCalls++;
            expect(request, Empty().writeToBuffer());
            return CheckMediaResponse(
              missing: ['missing.png'],
              unused: ['unused.png'],
              missingMediaNotes: [Int64(11), Int64(12)],
              haveTrash: true,
            ).writeToBuffer();
          case 2:
            final decoded = TrashMediaFilesRequest.fromBuffer(request);
            expect(decoded.fnames, ['unused.png']);
            return Empty().writeToBuffer();
          case 7:
            final decoded = NoteIdsAndTagsRequest.fromBuffer(request);
            expect(decoded.noteIds, [Int64(11), Int64(12)]);
            expect(decoded.tags, 'missing');
            return OpChangesWithCount(count: 2).writeToBuffer();
          case 3:
          case 4:
            expect(request, Empty().writeToBuffer());
            return Empty().writeToBuffer();
          default:
            fail('unexpected MediaService method $methodId');
        }
      });
      final repository = await _repository(backend);

      final result = await repository.checkMedia();
      await repository.trashUnusedMedia(result.unused);
      final taggedNotes = await repository.tagMissingMediaNotes(
        result.missingMediaNotes,
        tag: 'missing',
      );
      await repository.emptyMediaTrash();
      await repository.restoreMediaTrash();

      expect(checkCalls, 1);
      expect(result.missing, ['missing.png']);
      expect(result.unused, ['unused.png']);
      expect(result.missingMediaNotes.map((id) => id.toInt()), [11, 12]);
      expect(result.haveTrash, isTrue);
      expect(taggedNotes, 2);
      expect(backend.calls.map((call) => call.$1), [41, 41, 45, 41, 41]);
      expect(backend.calls.map((call) => call.$2), [0, 2, 7, 3, 4]);
    },
  );
}

Future<CollectionStatisticsMediaProvider> _repository(
  _FakeCoreBackend backend,
) async {
  final runtime = CollectionRuntime(
    locationForProfile: (_) async => '/tmp/collection.anki2',
    coreOwnsCollection: true,
    createCoreBackend: (_) async => backend,
    openCoreCollectionForProfile: (_, _, _) async {},
  );
  await runtime.openCore(const ProfileId('active'));
  return CollectionStatisticsMediaProvider(runtime);
}

final class _FakeCoreBackend implements CoreBackendTransport {
  _FakeCoreBackend(this.handler);

  final Uint8List Function(int serviceId, int methodId, Uint8List request)
  handler;
  final calls = <(int, int, Uint8List)>[];

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async {
    calls.add((serviceId, methodId, protobufRequest));
    return handler(serviceId, methodId, protobufRequest);
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) =>
      throw UnimplementedError();

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {}

  @override
  Future<void> closeCollection() async {}

  @override
  Future<void> close() async {}
}
