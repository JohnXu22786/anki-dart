/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/import_file.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/import_export.pbenum.dart' as csv;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
// Match the production collation on the independent read-only connections.
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

const _bom = [0xef, 0xbb, 0xbf];
const _comma = csv.CsvMetadata_Delimiter.COMMA;
const _semicolon = csv.CsvMetadata_Delimiter.SEMICOLON;
const _tab = csv.CsvMetadata_Delimiter.TAB;

const _badInputs = <(List<int>, CsvEncodingIssue, String)>[
  (
    [0xff, 0xfe, 0x61, 0, 0x2c, 0, 0x62, 0],
    CsvEncodingIssue.utf16,
    'The file uses UTF-16.',
  ),
  (
    [0xfe, 0xff, 0, 0x61, 0, 0x2c, 0, 0x62],
    CsvEncodingIssue.utf16,
    'The file uses UTF-16.',
  ),
  (
    [0xff, 0xfe, 0, 0, 0x61, 0, 0, 0],
    CsvEncodingIssue.utf32,
    'The file uses UTF-32.',
  ),
  (
    [0, 0, 0xfe, 0xff, 0, 0, 0, 0x61],
    CsvEncodingIssue.utf32,
    'The file uses UTF-32.',
  ),
  (
    [0x61, 0, 0x2c, 0, 0x62, 0],
    CsvEncodingIssue.nul,
    'The file contains unsupported NUL characters. Remove them from a copy if needed.',
  ),
  (
    [0, 0, 0, 0x61, 0, 0, 0, 0x2c],
    CsvEncodingIssue.nul,
    'The file contains unsupported NUL characters. Remove them from a copy if needed.',
  ),
  (
    [0x61, 0x2c, 0, 0x62],
    CsvEncodingIssue.nul,
    'The file contains unsupported NUL characters. Remove them from a copy if needed.',
  ),
  (
    [0x61, 0x2c, 0x62, 0x0a, 0x63, 0x2c, 0xe2, 0x82],
    CsvEncodingIssue.malformedUtf8,
    'The file contains invalid UTF-8.',
  ),
  (
    [0x61, 0x2c, 0xc0, 0xaf],
    CsvEncodingIssue.malformedUtf8,
    'The file contains invalid UTF-8.',
  ),
  (
    [..._bom, ..._bom, 0x61, 0x2c, 0x62],
    CsvEncodingIssue.repeatedBom,
    'The file starts with multiple UTF-8 byte-order marks.',
  ),
];

const _noticeSuffix =
    ' Save it as UTF-8 text (with at most one initial BOM) and import again.';

final class _CsvPicker implements ImportFilePicker {
  late ImportFile Function() next;

  @override
  Future<ImportFile?> pickImportFile() async => next();
}

void main() {
  test('strict CSV byte encoding rejects unsupported and ambiguous input before any delimiter parse', () {
    for (final (bytes, issue, _) in _badInputs) {
      final matcher = isA<CsvEncodingError>().having(
        (error) => error.issue,
        'issue',
        issue,
      );
      for (final delimiter in [_comma, _semicolon, _tab]) {
        expect(() => parseLocalCsvDocument(bytes, delimiter), throwsA(matcher));
        expect(
          () => parseLocalCsvDocument(
            bytes,
            delimiter,
            honorSeparatorDirective: false,
            detectDelimiterOnFailure: false,
          ),
          throwsA(matcher),
        );
        expect(() => decodeLocalCsvBytes(bytes, delimiter), throwsA(matcher));
      }
    }
    expect(
      () => parseLocalCsvDocument(_bom, _comma),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          'CSV file is empty.',
        ),
      ),
    );
    expect(
      () => parseLocalCsvDocument(utf8.encode('a,"b'), _comma),
      throwsA(allOf(isA<FormatException>(), isNot(isA<CsvEncodingError>()))),
    );
  });

  test('one file BOM and embedded FEFF survive strict CSV decoding and delimiter rerender', () {
    const data =
        '#separator:semicolon\n#html:true\n\ufeff中文;É😀\ufeff\n"\ufeffquoted";"line\none;two ""quote"""\n';
    final expected = [
      ['\ufeff中文', 'É😀\ufeff'],
      ['\ufeffquoted', 'line\none;two "quote"'],
    ];
    for (final prefix in [<int>[], _bom]) {
      final bytes = [...prefix, ...utf8.encode(data)];
      final parsed = parseLocalCsvDocument(bytes, _comma);
      expect(parsed.delimiter, _semicolon);
      expect(parsed.rows, expected);
      expect(parsed.directives, {'separator': 'semicolon', 'html': 'true'});
      expect(
        parseLocalCsvDocument(
          bytes,
          _semicolon,
          honorSeparatorDirective: false,
          detectDelimiterOnFailure: false,
        ).rows,
        expected,
      );
      expect(decodeLocalCsvBytes(bytes, _comma), expected);
    }
    expect(
      decodeLocalCsvBytes([..._bom, ...utf8.encode('a,\ufeffb\n')], _comma),
      [
        ['a', '\ufeffb'],
      ],
    );
    expect(decodeLocalCsvBytes(utf8.encode('"\ufefffirst",last\n'), _comma), [
      ['\ufefffirst', 'last'],
    ]);
    expect(decodeLocalCsvBytes(utf8.encode('#html:true\n\ufeff'), _comma), [
      ['\ufeff'],
    ]);
    // Protect syntax checks from the narrow quoting of a leading data FEFF.
    expect(
      () => parseLocalCsvDocument(
        utf8.encode('#html:true\n\ufeff"bad",x'),
        _comma,
      ),
      throwsFormatException,
    );
  });

  testWidgets(
    'actual SQLite picker rejects unsafe CSV encoding without writes and retries UTF-8 export round trip',
    (tester) async {
      final oldPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(
        () => SharedPreferencesAsyncPlatform.instance = oldPreferences,
      );
      final dir = Directory.systemTemp.createTempSync('anki-csv-encoding-');
      final target = ProfileId.defaultId;
      final control = ProfileId('encoding-control');
      final roundTrip = ProfileId('encoding-export-reimport');
      final strings = AppLocalizationsEn();
      String path(ProfileId profile) => '${dir.path}/${profile.value}.anki2';
      Directory mediaDir(ProfileId profile) =>
          Directory('${dir.path}/${profile.value}-media');
      CollectionRuntime? fixture;
      CollectionRuntime getRuntime() => fixture!;
      late CollectionDeckPickerRepository repository;
      late Database active;
      final picker = _CsvPicker();
      final messenger = GlobalKey<ScaffoldMessengerState>();
      var ioUnconfirmed = false;
      var failed = false;

      Future<void> real(String stage, Future<void> Function() action) async {
        final done = await tester.runAsync(() async {
          ioUnconfirmed = true;
          await Future<void>.sync(action)
              .whenComplete(() => ioUnconfirmed = false)
              .timeout(
                const Duration(seconds: 8),
                onTimeout: () =>
                    throw StateError('SQLite did not finish: $stage'),
              );
          return true;
        });
        expect(done, isTrue, reason: stage);
      }

      Future<void> open(ProfileId profile) async {
        final runtime = getRuntime();
        await runtime.switchProfile(profile, () async {});
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
        );
        expect(runtime.openProfileId, profile);
      }

      Future<void> seed(ProfileId profile, String marker, int seed) async {
        await open(profile);
        final storage = getRuntime().storage!;
        final types = await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        );
        final basic = types.firstWhere((type) => type.name == 'Basic');
        await storage.writeCollectionConfigInt64('curModel', basic.id.value);
        final note =
            models.Note.newNote(basic, randomU64: () => BigInt.from(seed))
              ..setField(0, marker)
              ..setField(1, 'Original $marker')
              ..prepareForUpdate(basic, normalizeText: false);
        await storage.addNote(note);
        final card = await storage.addCard(
          models.Card.newCard(
            noteId: note.id,
            templateIdx: 0,
            deckId: Int64.ONE,
            due: 0,
          ),
        );
        active.execute(
          'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
          [card.toInt()],
        );
        active.execute('INSERT INTO revlog VALUES (?,?,-1,3,9,4,2500,100,1)', [
          10000 + seed,
          card.toInt(),
        ]);
        File('${mediaDir(profile).path}/keep.bin')
            .writeAsBytesSync([seed, 0, 0xff]);
        await getRuntime().close();
      }

      Map<String, List<List<Object?>>> rows(Database db) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type,usn'),
        ])
          table: [
            for (final row in db.select(
              table == 'notes'
                  ? 'SELECT *, typeof(flds) AS flds_type, hex(flds) AS flds_hex, '
                        'typeof(sfld) AS sfld_type, hex(sfld) AS sfld_hex '
                        'FROM notes ORDER BY $order'
                  : 'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };

      Map<String, List<int>> media(ProfileId id) => {
        for (final entry in mediaDir(id).listSync().whereType<File>())
          entry.uri.pathSegments.last: entry.readAsBytesSync(),
      };

      Map<String, List<List<Object?>>> onDisk(ProfileId profile) {
        final db = sqlite3.open(path(profile), mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(db);
          return rows(db);
        } finally {
          db.close();
        }
      }

      String decodePhysicalUtf8(String hex) {
        // The independent observer reads exact stored bytes, not the
        // sqlite3 TEXT decoder which consumes a leading U+FEFF.
        expect(hex.length.isEven, isTrue);
        return utf8
            .decode([
              0x78,
              for (var offset = 0; offset < hex.length; offset += 2)
                int.parse(hex.substring(offset, offset + 2), radix: 16),
            ], allowMalformed: false)
            .substring(1);
      }

      List<(String, String)> fieldTags(Database db, Int64 deck) {
        expect(db.select('PRAGMA encoding').single.columnAt(0), 'UTF-8');
        return [
          for (final row in db.select(
            'SELECT hex(notes.flds) AS flds_hex, notes.tags FROM notes '
            'JOIN cards ON cards.nid=notes.id WHERE cards.did=? ORDER BY notes.id',
            [deck.toInt()],
          ))
            (
              decodePhysicalUtf8(row['flds_hex'] as String),
              row['tags'] as String,
            ),
        ];
      }

      List<(String, String)> coldFields(ProfileId profile, Int64 deck) {
        final db = sqlite3.open(path(profile), mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(db);
          return fieldTags(db, deck);
        } finally {
          db.close();
        }
      }

      Future<void> checkRealNoteReads(
        Int64 deck,
        List<(String, String)> expected,
      ) async {
        final storage = getRuntime().storage!;
        final ids = [
          for (final row in active.select(
            'SELECT notes.id FROM notes JOIN cards ON cards.nid=notes.id '
            'WHERE cards.did=? ORDER BY notes.id',
            [deck.toInt()],
          ))
            Int64.parseInt(row['id'].toString()),
        ];
        expect(ids.length, expected.length);
        final beforeReads = rows(active);
        final notes = await storage.getNotesByIds(ids);
        expect(
          notes.map((note) => note.fields.join('\x1f')).toList(),
          expected.map((row) => row.$1).toList(),
        );
        for (final (index, id) in ids.indexed) {
          final note = (await storage.getNote(id))!;
          expect(note.fields.join('\x1f'), expected[index].$1);
          expect(note.tags, expected[index].$2.trim().split(' '));
        }
        expect(rows(active), beforeReads);
      }

      Future<void> mount(ProfileId profile) async {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(profile),
            scaffoldMessengerKey: messenger,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: DeckPickerScreen(
              repository: repository,
              profileId: profile.value,
              importFilePicker: picker,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final title = find.text(strings.csvPreviewTitle);
      final submit = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, strings.csvPreviewSubmit),
      );
      final progress = find.text(strings.importInProgress, skipOffstage: false);
      bool enabled() =>
          submit.evaluate().length == 1 &&
          tester.widget<FilledButton>(submit).onPressed != null;

      Future<void> pumpUntil(bool Function() condition, String stage) async {
        final elapsed = Stopwatch()..start();
        while (!condition() && elapsed.elapsed < const Duration(seconds: 5)) {
          await tester.pump(const Duration(milliseconds: 16));
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(condition(), isTrue, reason: stage);
        await tester.pump(const Duration(milliseconds: 350));
      }

      Future<void> pick(Future<void> Function() wait) async {
        await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
        await tester.pumpAndSettle();
        await real('actual Deck Picker import', () async {
          await tester.tap(find.text('Import'));
          await wait();
        });
      }

      Future<void> clearObserved() async {
        messenger.currentState!.clearSnackBars();
        await tester.pumpAndSettle();
      }

      void selectBytes(List<int> bytes, {String name = 'encoding.csv'}) {
        picker.next = () => ImportFile.fromBytes(name: name, bytes: bytes);
      }

      Future<void> preview() async {
        await pick(
          () => pumpUntil(() => title.evaluate().length == 1, 'CSV preview'),
        );
        expect(title, findsOneWidget);
      }

      Future<void> finish() async {
        expect(enabled(), isTrue);
        final route = ModalRoute.of(tester.element(progress))!;
        await real('confirm actual CSV import', () async {
          var finished = false;
          final done = route.completed.then((_) => finished = true);
          await tester.ensureVisible(submit);
          await tester.pump();
          expect(submit.hitTestable(), findsOneWidget);
          await tester.tap(submit);
          await pumpUntil(() => finished, 'CSV progress route completed');
          await done;
        });
        expect(title, findsNothing);
      }

      try {
        late Int64 selectedDeck;
        late Map<String, List<List<Object?>>> beforeTarget, beforeControl;
        late Map<String, List<int>> targetMedia, controlMedia;
        await real(
          'open real runtime and seed independent SQLite collections',
          () async {
            fixture = CollectionRuntime(
              locationForProfile: (profile) async => path(profile),
              createDriverForProfile: (profile) async {
                final media = mediaDir(profile)..createSync(recursive: true);
                return CollectionSqliteDriver(
                  openDatabase: (filename) => active = sqlite3.open(filename),
                  mediaStorage: DirectoryCollectionMediaStorage(media),
                );
              },
            );
            repository = CollectionDeckPickerRepository(getRuntime());
            await seed(control, 'Control card', 2);
            await seed(target, 'Original target card', 1);
            await open(target);
            await repository.createDeck('Encoding imports');
            final storage = getRuntime().storage!;
            selectedDeck = storage.csvDecks['Encoding imports']!;
            await storage.writeCollectionConfigInt64('curDeck', selectedDeck);
            beforeTarget = rows(active);
            beforeControl = onDisk(control);
            targetMedia = media(target);
            controlMedia = media(control);
            expect(beforeTarget['revlog'], hasLength(1));
            expect(beforeControl['revlog'], hasLength(1));
            expect(targetMedia['keep.bin'], [1, 0, 0xff]);
            expect(controlMedia['keep.bin'], [2, 0, 0xff]);
          },
        );
        await mount(target);

        Future<void> reject(String notice) async {
          await pick(
            () => pumpUntil(
              () => find.text(notice).evaluate().length == 1,
              'Precise CSV rejection: $notice',
            ),
          );
          expect(title, findsNothing);
          expect(progress, findsNothing);
          expect(find.textContaining('new, '), findsNothing);
          await real('rejection live and cold target/control rows and physical media unchanged', () async {
            expect(rows(active), beforeTarget);
            expect(media(target), targetMedia);
            await getRuntime().close();
            expect(onDisk(target), beforeTarget);
            expect(onDisk(control), beforeControl);
            expect(media(target), targetMedia);
            expect(media(control), controlMedia);
            await open(target);
          });
          await clearObserved();
        }

        for (final (bytes, _, notice) in _badInputs) {
          selectBytes(bytes);
          await reject('$notice$_noticeSuffix');
        }
        // A BOM-only file is empty, not an encoding corruption.
        selectBytes(_bom);
        await reject(strings.importFailed);
        // Declared oversized inputs are rejected before the stream is read.
        var streamRead = false;
        Stream<Uint8List> huge() async* {
          streamRead = true;
          yield Uint8List.fromList(_bom);
        }

        picker.next = () => ImportFile.fromByteStream(
          name: 'too-big.csv',
          byteStream: huge(),
          size: maxLocalCsvBytes + 1,
        );
        await reject(strings.importFailed);
        expect(streamRead, isFalse);

        // Corrected UTF-8 retry through actual picker. Initially comma, then
        // the user chooses the actual semicolon delimiter and confirms.
        selectBytes(
          utf8.encode(
            '#html:true\n#tags column:3\n\ufeff中文;É😀\ufeff;tag-one\n',
          ),
        );
        await preview();
        final delimiter = find.byWidgetPredicate(
          (widget) =>
              widget is DropdownButtonFormField<csv.CsvMetadata_Delimiter>,
        );
        await real('rerender a valid UTF-8 preview under semicolon', () async {
          await tester.ensureVisible(delimiter);
          await tester.pump();
          await tester.tap(delimiter);
          final choice = find.text(strings.csvPreviewSemicolon).hitTestable();
          await pumpUntil(
            () => choice.evaluate().length == 1,
            'semicolon option',
          );
          await tester.tap(choice);
          await pumpUntil(
            () =>
                enabled() &&
                find
                    .text('\ufeff中文  |  É😀\ufeff  |  tag-one')
                    .evaluate()
                    .isNotEmpty,
            'new valid semicolon preview',
          );
        });
        await finish();
        expect(
          find.text(strings.importComplete('1 new, 0 updated')),
          findsOneWidget,
        );
        await clearObserved();

        // Quoted leading FEFF, non-BMP text and multiline/escaped delimiter.
        selectBytes([
          ..._bom,
          ...utf8.encode(
            '#html:true\n#tags column:3\n"\ufeffquoted😀","line\none, two ""quote""\ufeff",tag-two\n',
          ),
        ]);
        await preview();
        await finish();
        expect(
          find.text(strings.importComplete('1 new, 0 updated')),
          findsOneWidget,
        );
        await clearObserved();

        late List<(String, String)> imported;
        late List<int> exportedBytes;
        late Map<String, List<List<Object?>>> afterTarget;
        await real(
          'exact persisted fields, actual local export and cold readback',
          () async {
            imported = fieldTags(active, selectedDeck);
            expect(imported, [
              ('\ufeff中文\x1fÉ😀\ufeff', ' tag-one '),
              ('\ufeffquoted😀\x1fline\none, two "quote"\ufeff', ' tag-two '),
            ]);
            await checkRealNoteReads(selectedDeck, imported);
            final exported = await getRuntime().storage!.exportText(
              cards: false,
              options: const CollectionTextExportOptions(
                includeHtml: true,
                includeTags: true,
              ),
              deckId: selectedDeck,
            );
            expect(exported.count, 2);
            // The production exporter emits directives, not a file BOM.
            expect(
              exported.text,
              startsWith(
                '#separator:tab\n#html:true\n#tags column:3\n\ufeff中文\t',
              ),
            );
            exportedBytes = utf8.encode(exported.text);
            expect(parseLocalCsvDocument(exportedBytes, _comma).rows, [
              ['\ufeff中文', 'É😀\ufeff', 'tag-one'],
              ['\ufeffquoted😀', 'line\none, two "quote"\ufeff', 'tag-two'],
            ]);
            afterTarget = rows(active);
            expect(
              afterTarget['notes'],
              hasLength(beforeTarget['notes']!.length + 2),
            );
            expect(
              afterTarget['cards'],
              hasLength(beforeTarget['cards']!.length + 2),
            );
            for (final table in ['notes', 'cards']) {
              final originals = beforeTarget[table]!;
              final ids = originals.map((row) => row.first).toSet();
              expect(
                afterTarget[table]!
                    .where((row) => ids.contains(row.first))
                    .toList(),
                originals,
              );
            }
            expect(afterTarget['revlog'], beforeTarget['revlog']);
            expect(afterTarget['graves'], beforeTarget['graves']);
            await getRuntime().close();
            expect(onDisk(target), afterTarget);
            expect(coldFields(target, selectedDeck), imported);
            expect(onDisk(control), beforeControl);
            expect(media(target), targetMedia);
            expect(media(control), controlMedia);
            await open(roundTrip);
            final storage = getRuntime().storage!;
            final basic = (await storage.getNotetypesByIds(
              await storage.getAllNotetypeIds(),
            )).firstWhere((type) => type.name == 'Basic');
            await storage.writeCollectionConfigInt64(
              'curModel',
              basic.id.value,
            );
          },
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await mount(roundTrip);
        selectBytes(exportedBytes, name: 'export.txt');
        await preview();
        await finish();
        expect(
          find.text(strings.importComplete('2 new, 0 updated')),
          findsOneWidget,
        );
        late Map<String, List<List<Object?>>> afterRoundTrip;
        await real('own UTF-8 export imported through actual picker into fresh owner, cold proof', () async {
          expect(fieldTags(active, Int64.ONE), imported);
          await checkRealNoteReads(Int64.ONE, imported);
          afterRoundTrip = rows(active);
          expect(afterRoundTrip['notes'], hasLength(2));
          expect(afterRoundTrip['cards'], hasLength(2));
          expect(afterRoundTrip['revlog'], isEmpty);
          expect(afterRoundTrip['graves'], isEmpty);
          await getRuntime().close();
          expect(onDisk(roundTrip), afterRoundTrip);
          expect(coldFields(roundTrip, Int64.ONE), imported);
          expect(onDisk(target), afterTarget);
          expect(coldFields(target, selectedDeck), imported);
          expect(onDisk(control), beforeControl);
          expect(media(target), targetMedia);
          expect(media(control), controlMedia);
        });
      } on Object {
        failed = true;
        rethrow;
      } finally {
        try {
          await tester.pumpWidget(const SizedBox.shrink());
          for (
            var frame = 0;
            tester.binding.hasScheduledFrame && frame < 20;
            frame++
          ) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          expect(tester.binding.hasScheduledFrame, isFalse);
          if (!ioUnconfirmed) {
            if (fixture != null) {
              await real('close unmounted fixture', getRuntime().close);
            }
            dir.deleteSync(recursive: true);
          }
        } on Object {
          if (!failed) rethrow;
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
