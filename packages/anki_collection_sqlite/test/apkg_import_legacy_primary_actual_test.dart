// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:archive/archive.dart';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

const _guid = 'a1705-real';
const _sentinelGuid = 'a1705-compat-only';
const _fields = ['A17-05 real question', 'A17-05 real answer'];
const _controlMedia = [0, 255, 19, 4];
const _tables = [
  'notes',
  'cards',
  'revlog',
  'graves',
  'notetypes',
  'fields',
  'templates',
  'decks',
  'deck_config',
  'tags',
  'config',
  'col',
];
final _sourceClock = DateTime.utc(2026, 5, 1, 12);
final _destinationClock = DateTime.utc(2026, 5, 2, 12);

// Old runtime proof retained separately; these exact new guards must really execute.
enum _LegacyGuard {
  databaseVersion,
  layoutVersion,
  modelId,
  modelKind,
  fieldOrdinal,
  templateOrdinal,
  templateFormat,
  duplicateJsonKey,
  invalidJson,
  unsafeSchema,
  modelReference,
  duplicateGuid,
  cardReference,
  scheduling,
  reviewHistory,
  filteredOrigin,
  multipleDecks,
  occupiedTarget,
  destinationGuid,
  modelCount,
  fieldCount,
  templateCount,
  noteCount,
  cardCount,
}

const _legacyGuardMessage = <_LegacyGuard, String>{
  _LegacyGuard.databaseVersion:
      'Only current schema 18 APKG collection databases are supported.',
  _LegacyGuard.layoutVersion: 'Legacy APKG: incompatible package layout.',
  _LegacyGuard.modelId: 'Legacy APKG: invalid model ID.',
  _LegacyGuard.modelKind: 'Legacy APKG: unsupported note type kind.',
  _LegacyGuard.fieldOrdinal: 'Legacy APKG: invalid field ordinal.',
  _LegacyGuard.templateOrdinal: 'Legacy APKG: invalid template ordinal.',
  _LegacyGuard.templateFormat: 'Legacy APKG: incompatible template format.',
  _LegacyGuard.duplicateJsonKey: 'Legacy APKG: duplicate JSON key.',
  _LegacyGuard.invalidJson: 'Legacy APKG: invalid JSON.',
  _LegacyGuard.unsafeSchema: 'Legacy APKG: unsafe schema.',
  _LegacyGuard.modelReference: 'Legacy APKG: missing model reference.',
  _LegacyGuard.duplicateGuid: 'Legacy APKG: duplicate source GUID.',
  _LegacyGuard.cardReference: 'Legacy APKG: invalid card reference.',
  _LegacyGuard.scheduling: 'Legacy APKG: non-new scheduling is unsupported.',
  _LegacyGuard.reviewHistory: 'Legacy APKG: review history is unsupported.',
  _LegacyGuard.filteredOrigin:
      'Legacy APKG: filtered card origin is unsupported.',
  _LegacyGuard.multipleDecks:
      'Legacy APKG: multiple source decks are unsupported.',
  _LegacyGuard.occupiedTarget: 'Legacy APKG: destination target is occupied.',
  _LegacyGuard.destinationGuid: 'Legacy APKG: destination GUID already exists.',
  _LegacyGuard.modelCount: 'Legacy APKG: note type count exceeds 100.',
  _LegacyGuard.fieldCount: 'Legacy APKG: field count exceeds 200.',
  _LegacyGuard.templateCount: 'Legacy APKG: template count exceeds 200.',
  _LegacyGuard.noteCount: 'Legacy APKG: note count exceeds 100000.',
  _LegacyGuard.cardCount: 'Legacy APKG: card count exceeds 200000.',
};
Matcher _rejected(String message) =>
    isA<CollectionApkgImportRejectedException>().having(
      (error) => error.message,
      'message',
      message,
    );

void main() {
  late _Sources sources;
  var preserve = false;
  var initialized = false;
  setUpAll(() async {
    sources = await _Sources.create();
    initialized = true;
  });
  tearDownAll(() async {
    if (initialized && !preserve) await sources.root.delete(recursive: true);
  });

  Future<void> run(
    Future<void> Function(_Target target) body, {
    bool occupied = false,
    bool existingGuidOutsideTarget = false,
    bool? normalize,
  }) async {
    final target = _Target(
      await sources.root.createTemp('target-'),
      occupied: occupied,
      existingGuidOutsideTarget: existingGuidOutsideTarget,
    );
    try {
      await target.seed(normalize: normalize);
      await body(target);
      await sources.verifyOriginals();
      await target.close();
      await target.root.delete(recursive: true);
    } catch (error, stack) {
      preserve = true;
      try {
        await target.close();
      } catch (secondary, secondStack) {
        stderr.writeln('A17-05 secondary close: $secondary\n$secondStack');
      }
      stderr.writeln(
        'A17-05 retained disposable source/target: ${target.root.path}',
      );
      Error.throwWithStackTrace(error, stack);
    }
  }

  for (final legacyLayout in [false, true]) {
    test(
      'A17-05 existing schema18 primary actual import (legacy layout=$legacyLayout)',
      () async {
        await run((target) async {
          final package = sources.package(
            sources.current,
            legacy: legacyLayout,
          );
          await target.success(package, sources.current, sources);
        });
      },
    );
  }

  test(
    'A17-05 genuine Legacy2 schema11 primary imports ordinary Basic, never dummy',
    () async {
      await run((target) async {
        // Old actual red was the normalized-table gate; now require true import.
        final package = sources.package(sources.legacy);
        await target.success(package, sources.legacy, sources);
      });
    },
  );

  test(
    'A17-05 invalid metadata and incompatible primary never fall back to compatibility DB',
    () async {
      await run((target) async {
        final actual = sources.package(sources.current);
        final malformed = _replaceEntries(actual, {
          'meta': [0x08, 0x63],
        });
        await target.reject(
          malformed,
          primary: null,
          matcher: _rejected(
            'Only legacy Anki package version 2 is supported.',
          ),
        );
        final truncated = _replaceEntries(actual, {
          'meta': [0x08],
        });
        await target.reject(
          truncated,
          primary: null,
          matcher: _rejected('The APKG metadata is invalid.'),
        );
        final wrongVersion = await sources.mutate('unsupported-ver', (db) {
          db.execute('UPDATE col SET ver=12');
        });
        await target.rejectLegacy(
          sources.package(wrongVersion),
          wrongVersion,
          _LegacyGuard.databaseVersion,
        );
        final badNormalizedVersion = await sources.mutate(
          'normalized-unsupported-version',
          (db) {
            db.execute('UPDATE col SET ver=12');
          },
          from: sources.current,
        );
        await target.reject(
          sources.package(badNormalizedVersion),
          primary: badNormalizedVersion,
          matcher: _rejected(
            'Only current schema 18 APKG collection databases are supported.',
          ),
        );
        // A current package must not use the legacy projection solely because
        // its primary DB has schema11; its compatibility member is separate.
        await target.rejectLegacy(
          sources.package(sources.legacy, legacy: false),
          sources.legacy,
          _LegacyGuard.layoutVersion,
        );
        // A valid real compatibility DB is deliberately present. Broken
        // primary bytes cannot cause fallback to the sentinel note.
        await target.reject(
          sources.package(Uint8List.fromList([0, 1, 2])),
          primary: null,
          matcher: _rejected('The APKG collection database is invalid.'),
        );
        final extra = _replaceEntries(
          actual,
          {},
          added: [
            ArchiveFile.bytes('outside', [1]),
          ],
        );
        await target.reject(
          extra,
          primary: null,
          matcher: _rejected(
            'An APKG entry exceeds its type-specific size limit.',
          ),
        );
        final emptyExtra = _replaceEntries(
          actual,
          {},
          added: [ArchiveFile.bytes('outside', [])],
        );
        _assertEmptyZipMember(emptyExtra, 'outside');
        await target.reject(
          emptyExtra,
          primary: null,
          matcher: _rejected('The APKG contains unsupported entries.'),
        );
        await target.replayAndRecover(sources);
      });
    },
  );

  final badModelGuards = {
    'wrong model id': _LegacyGuard.modelId,
    'unsupported kind': _LegacyGuard.modelKind,
    'duplicate field ordinal': _LegacyGuard.fieldOrdinal,
    'missing template ordinal': _LegacyGuard.templateOrdinal,
    'incompatible Q format': _LegacyGuard.templateFormat,
  };
  final badModels =
      <String, void Function(Map<String, dynamic>, Map<String, dynamic>)>{
        'wrong model id': (models, model) => model['id'] = 0,
        'unsupported kind': (models, model) => model['type'] = 2,
        'duplicate field ordinal': (models, model) =>
            (model['flds'] as List)[1]['ord'] = 0,
        'missing template ordinal': (models, model) =>
            (model['tmpls'] as List)[0].remove('ord'),
        'incompatible Q format': (models, model) =>
            (model['tmpls'] as List)[0]['qfmt'] = '{{MissingField}}',
      };
  for (final item in badModels.entries) {
    test(
      'A17-05 legacy primary rejects ${item.key} with zero target changes',
      () async {
        await run((target) async {
          final source = await sources.mutate(item.key, (db) {
            final models = _models(db);
            final model = models.values.single as Map<String, dynamic>;
            item.value(models, model);
            db.execute('UPDATE col SET models=?', [jsonEncode(models)]);
          });
          await target.rejectLegacy(
            sources.package(source),
            source,
            badModelGuards[item.key]!,
          );
          await target.replayAndRecover(sources);
        });
      },
    );
  }

  test(
    'A17-05 legacy rejects nested duplicate JSON keys and ordinary catalog ambiguity',
    () async {
      await run((target) async {
        final nested = await sources.mutate('duplicate-json-key', (db) {
          final models =
              db.select('SELECT models FROM col').single.columnAt(0) as String;
          final modelKey = _models(db).keys.single;
          final needle = '"$modelKey":{';
          expect(needle.allMatches(models), hasLength(1));
          // Two JSON id keys after escape decoding, even with identical data.
          final duplicate = models.replaceFirst(
            needle,
            '"$modelKey":{"i\\u0064":$modelKey,',
          );
          expect(duplicate, isNot(models));
          db.execute('UPDATE col SET models=?', [duplicate]);
        });
        await target.rejectLegacy(
          sources.package(nested),
          nested,
          _LegacyGuard.duplicateJsonKey,
        );
        final badText = await sources.mutate('invalid-json', (db) {
          db.execute('UPDATE col SET models=?', ['{']);
        });
        await target.rejectLegacy(
          sources.package(badText),
          badText,
          _LegacyGuard.invalidJson,
        );
        final generated = await sources.mutate('unsafe-schema', (db) {
          // Trigger is never executed; this material is a disposable malicious
          // source catalog, not a normal legacy file or a modified user DB.
          db.execute(
            'CREATE TRIGGER unsafe_apkg AFTER UPDATE ON notes BEGIN '
            'UPDATE notes SET guid=\'unsafe\'; END',
          );
        });
        await target.rejectLegacy(
          sources.package(generated),
          generated,
          _LegacyGuard.unsafeSchema,
        );
        await target.replayAndRecover(sources);
      });
    },
  );

  test(
    'A17-05 legacy rejects missing model, duplicate GUID and missing card reference',
    () async {
      await run((target) async {
        final missingMid = await sources.mutate('missing-mid', (db) {
          db.execute('UPDATE notes SET mid=0');
        });
        await target.rejectLegacy(
          sources.package(missingMid),
          missingMid,
          _LegacyGuard.modelReference,
        );
        final duplicates = await sources.mutate('duplicate-guid', (db) {
          db.execute(
            'INSERT INTO notes(id,guid,mid,mod,usn,tags,flds,sfld,csum,flags,data) '
            'SELECT id+1,guid,mid,mod,usn,tags,flds,sfld,csum,flags,data FROM notes',
          );
          db.execute(
            'INSERT INTO cards(id,nid,did,ord,mod,usn,type,queue,due,ivl,'
            'factor,reps,lapses,left,odue,odid,flags,data) SELECT id+1,nid+1,'
            'did,ord,mod,usn,type,queue,due+1,ivl,factor,reps,lapses,left,'
            'odue,odid,flags,data FROM cards',
          );
        });
        await target.rejectLegacy(
          sources.package(duplicates),
          duplicates,
          _LegacyGuard.duplicateGuid,
        );
        final missingCard = await sources.mutate('missing-card-note', (db) {
          db.execute('UPDATE cards SET nid=0');
        });
        await target.rejectLegacy(
          sources.package(missingCard),
          missingCard,
          _LegacyGuard.cardReference,
        );
        await target.replayAndRecover(sources);
      });
    },
  );

  test(
    'A17-05 legacy scope rejects non-new scheduling, revlog, filtered and multiple decks',
    () async {
      await run((target) async {
        final scheduled = await sources.mutate('scheduled', (db) {
          db.execute('UPDATE cards SET type=2,queue=2,ivl=7,reps=1');
        });
        await target.rejectLegacy(
          sources.package(scheduled),
          scheduled,
          _LegacyGuard.scheduling,
        );
        final logged = await sources.mutate('review-log', (db) {
          db.execute(
            'INSERT INTO revlog(id,cid,usn,ease,ivl,lastIvl,factor,time,type) '
            'SELECT id+100,cards.id,-1,3,7,4,2500,400,1 FROM cards',
          );
        });
        await target.rejectLegacy(
          sources.package(logged),
          logged,
          _LegacyGuard.reviewHistory,
        );
        final filtered = await sources.mutate('filtered-origin', (db) {
          db.execute('UPDATE cards SET odid=did,odue=due');
        });
        await target.rejectLegacy(
          sources.package(filtered),
          filtered,
          _LegacyGuard.filteredOrigin,
        );
        final multi = await sources.mutate('two-decks', (db) {
          final did =
              db.select('SELECT did FROM cards').single.columnAt(0) as int;
          final decks =
              jsonDecode(
                    db.select('SELECT decks FROM col').single.columnAt(0)
                        as String,
                  )
                  as Map<String, dynamic>;
          final original = decks[did.toString()] as Map<String, dynamic>;
          expect(original['dyn'], 0);
          final newDid = did + 1;
          expect(decks.containsKey(newDid.toString()), isFalse);
          decks[newDid.toString()] = {
            ...original,
            'id': newDid,
            'name': 'Other source',
          };
          db.execute('UPDATE col SET decks=?', [jsonEncode(decks)]);
          db.execute(
            'INSERT INTO notes(id,guid,mid,mod,usn,tags,flds,sfld,csum,flags,data) '
            'SELECT id+1,?,mid,mod,usn,tags,flds,sfld,csum,flags,data FROM notes',
            ['a1705-second-source'],
          );
          db.execute(
            'INSERT INTO cards(id,nid,did,ord,mod,usn,type,queue,due,ivl,'
            'factor,reps,lapses,left,odue,odid,flags,data) SELECT id+1,nid+1,?,'
            'ord,mod,usn,type,queue,due+1,ivl,factor,reps,lapses,left,odue,odid,'
            'flags,data FROM cards',
            [newDid],
          );
          expect(
            db
                .select('SELECT DISTINCT did FROM cards')
                .map((r) => r.columnAt(0))
                .toSet(),
            {did, newDid},
          );
        });
        await target.rejectLegacy(
          sources.package(multi),
          multi,
          _LegacyGuard.multipleDecks,
        );
        await target.replayAndRecover(sources);
      });
    },
  );

  for (final occupied in [true, false]) {
    test(
      'A17-05 legacy rejects ${occupied ? 'occupied target' : 'existing GUID outside target'}',
      () async {
        await run(
          (target) async {
            await target.rejectLegacy(
              sources.package(sources.legacy),
              sources.legacy,
              occupied
                  ? _LegacyGuard.occupiedTarget
                  : _LegacyGuard.destinationGuid,
            );
            await target.verifyHistoryReplay();
            await target.coldFailure();
            // A separate otherwise valid schema18 package retains the existing
            // ordinary selective-import contract; no policy change for it here.
          },
          occupied: occupied,
          existingGuidOutsideTarget: !occupied,
        );
      },
    );
  }

  final catalogGuards = {
    '101 models': _LegacyGuard.modelCount,
    '201 fields': _LegacyGuard.fieldCount,
    '201 templates': _LegacyGuard.templateCount,
  };
  for (final (label, alter) in <(String, void Function(Database))>[
    (
      '101 models',
      (db) {
        final original = _models(db).values.single as Map<String, dynamic>;
        final values = {
          for (var i = 1; i <= 101; i++)
            '$i': {...original, 'id': i, 'name': 'Type$i'},
        };
        db.execute('UPDATE col SET models=?', [jsonEncode(values)]);
      },
    ),
    (
      '201 fields',
      (db) {
        final models = _models(db);
        final model = models.values.single as Map<String, dynamic>;
        final field = (model['flds'] as List).first as Map<String, dynamic>;
        model['flds'] = [
          for (var i = 0; i < 201; i++) {...field, 'ord': i, 'name': 'Field$i'},
        ];
        db.execute('UPDATE col SET models=?', [jsonEncode(models)]);
      },
    ),
    (
      '201 templates',
      (db) {
        final models = _models(db);
        final model = models.values.single as Map<String, dynamic>;
        final template = (model['tmpls'] as List).first as Map<String, dynamic>;
        model['tmpls'] = [
          for (var i = 0; i < 201; i++)
            {...template, 'ord': i, 'name': 'Template$i'},
        ];
        db.execute('UPDATE col SET models=?', [jsonEncode(models)]);
      },
    ),
  ]) {
    test(
      'A17-05 legacy bounded catalog rejects $label before any destination write',
      () async {
        await run((target) async {
          final source = await sources.mutate(label, alter);
          await target.rejectLegacy(
            sources.package(source),
            source,
            catalogGuards[label]!,
          );
          await target.replayAndRecover(sources);
        });
      },
    );
  }

  test(
    'A17-05 unsafe media and entry-count limits, native atomic media capability stays closed',
    () async {
      await run((target) async {
        final base = sources.package(sources.current);
        final unsafeMedia = _replaceEntries(
          base,
          {'media': utf8.encode('{"0":"../outside.bin"}')},
          added: [
            ArchiveFile.bytes('0', [1]),
          ],
        );
        await target.reject(
          unsafeMedia,
          primary: null,
          matcher: _rejected('The APKG contains an unsafe media name.'),
        );
        final tooMany = _replaceEntries(
          base,
          {},
          added: [
            for (var i = 0; i < 2049; i++) ArchiveFile.bytes('extra$i', [0]),
          ],
        );
        await target.reject(
          tooMany,
          primary: null,
          matcher: _rejected('Too many package entries.'),
        );
        // Native directory media is an actual non-atomic store, not the Web
        // media importer. The existing file cannot be overwritten; this is a
        // capability-boundary test, NOT a real Web atomic collision test.
        final conflict = ApkgPackageBuilder.build(
          collectionDatabase: sources.current,
          compatibilityDatabase: sources.sentinel,
          legacy: true,
          mediaFiles: {
            'control.bin': Uint8List.fromList([99, 98]),
          },
        );
        await target.reject(
          conflict,
          primary: sources.current,
          matcher: isA<PortableIoUnsupported>().having(
            (error) => error.capability,
            'capability',
            'atomic collection media import',
          ),
        );
        await target.replayAndRecover(sources);
      });
    },
  );

  for (final registry in [false, true]) {
    test(
      'A17-05 real SQLite Legacy2 primary with pinned Core-derived shape registry=' +
          registry.toString(),
      () async {
        await run((target) async {
          final source = await sources.coreShape(registry: registry);
          await target.success(sources.package(source), source, sources);
          expect(
            target.db.select('SELECT 1 FROM tags WHERE tag=?', [
              'registry-only',
            ]),
            isEmpty,
          );
        });
      },
    );
  }

  test(
    'A17-05 rejects unsupported source config and dangling media in otherwise valid Core shape',
    () async {
      await run((target) async {
        final core = await sources.coreShape();
        for (final (label, message, change)
            in <(String, String, void Function(Database))>[
              (
                'creation offset',
                'unsupported collection configuration',
                (db) {
                  final m =
                      jsonDecode(
                            db.select('SELECT conf FROM col').single.columnAt(0)
                                as String,
                          )
                          as Map<String, dynamic>;
                  m['creationOffset'] = 999999;
                  db.execute('UPDATE col SET conf=?', [jsonEncode(m)]);
                },
              ),
              (
                'unknown config',
                'unsupported collection configuration',
                (db) {
                  final m =
                      jsonDecode(
                            db.select('SELECT conf FROM col').single.columnAt(0)
                                as String,
                          )
                          as Map<String, dynamic>;
                  m['unexpected'] = true;
                  db.execute('UPDATE col SET conf=?', [jsonEncode(m)]);
                },
              ),
              (
                'tag registry type',
                'invalid source tag registry',
                (db) => db.execute('UPDATE col SET tags=?', ['{"scope":"0"}']),
              ),
              (
                'source deck override',
                'unsupported source deck configuration',
                (db) {
                  final m =
                      jsonDecode(
                            db
                                    .select('SELECT decks FROM col')
                                    .single
                                    .columnAt(0)
                                as String,
                          )
                          as Map<String, dynamic>;
                  (m['1'] as Map<String, dynamic>)['newLimit'] = 1;
                  db.execute('UPDATE col SET decks=?', [jsonEncode(m)]);
                },
              ),
              (
                'source preset float',
                'unsupported source preset',
                (db) {
                  final m =
                      jsonDecode(
                            db
                                    .select('SELECT dconf FROM col')
                                    .single
                                    .columnAt(0)
                                as String,
                          )
                          as Map<String, dynamic>;
                  ((m['1'] as Map<String, dynamic>)['rev']
                          as Map<String, dynamic>)['ease4'] =
                      1.31;
                  db.execute('UPDATE col SET dconf=?', [jsonEncode(m)]);
                },
              ),
              (
                'media HTML',
                'media or markup references are unsupported',
                (db) => db.execute('UPDATE notes SET flds=?', [
                  _fields.first + '\x1f<img src="missing.png">',
                ]),
              ),
              (
                'media sound',
                'media or markup references are unsupported',
                (db) => db.execute('UPDATE notes SET flds=?', [
                  _fields.first + '\x1f[sound:control.bin]',
                ]),
              ),
              (
                'media LaTeX',
                'media or markup references are unsupported',
                (db) => db.execute('UPDATE notes SET flds=?', [
                  _fields.first + '\x1f[latex]x[/latex]',
                ]),
              ),
              (
                'media entity',
                'media or markup references are unsupported',
                (db) => db.execute('UPDATE notes SET flds=?', [
                  _fields.first + '\x1f&lt;img src="missing.png"&gt;',
                ]),
              ),
            ]) {
          final source = await sources.mutate(label, change, from: core);
          await target.reject(
            sources.package(source),
            primary: source,
            matcher: _rejected('Legacy APKG: $message.'),
          );
        }
        await target.replayAndRecover(sources);
      });
    },
  );

  for (final normalize in [true, false]) {
    test(
      'A17-05 actual normalized legacy field cannot synthesize media (NFC=' +
          normalize.toString() +
          ')',
      () async {
        await run((target) async {
          expect(target.storage.editorNormalizesNoteText, normalize);
          for (final (label, raw, normalized) in <(String, String, String)>[
            ('split sound CR', '[sou\rnd:control.bin]', '[sound:control.bin]'),
            (
              'split sound ASCII control',
              '[sou\u0001nd:control.bin]',
              '[sound:control.bin]',
            ),
            (
              'split entity CR',
              '&l\rt;img src="control.bin"&gt;',
              '&lt;img src="control.bin"&gt;',
            ),
            (
              'split entity DEL',
              '&l\u007ft;img src="missing.png"&gt;',
              '&lt;img src="missing.png"&gt;',
            ),
          ]) {
            // Source control bytes are genuine SQLite TEXT, not an already
            // normalized string or a fake callback. The existing normalizer
            // removes the controls regardless of NFC; the admitted transaction
            // must reject the resulting sound/entity markup before any write.
            expect(raw, isNot(normalized));
            expect(
              normalizeNoteField(raw, normalizeText: normalize),
              normalized,
            );
            final source = await sources.mutate(label, (db) {
              final physical = _fields.first + '\x1f' + raw;
              db.execute('UPDATE notes SET flds=?', [physical]);
              final row = db
                  .select(
                    "SELECT typeof(flds),hex(CAST(flds AS BLOB)) FROM notes",
                  )
                  .single;
              expect(row.values, ['text', _sqlHexText(physical)]);
            });
            await target.reject(
              sources.package(source),
              primary: source,
              matcher: _rejected(
                'Legacy APKG: media or markup references are unsupported.',
              ),
            );
          }
          await target.verifyHistoryReplay();
          await target.coldFailure();
          expect(
            target.storage.readCollectionConfig('normalize_note_text'),
            normalize,
          );
          expect(target.storage.editorNormalizesNoteText, normalize);
          // Ordinary normalization remains allowed. These controls disappear
          // without assembling a media directive, and the existing full
          // success oracle verifies exactly the original safe field values.
          const safeRaw = 'A17-05 real an\u007fs\u0001w\rer';
          expect(
            normalizeNoteField(safeRaw, normalizeText: normalize),
            _fields.last,
          );
          final safe = await sources.mutate('plain text normalizes safely', (
            db,
          ) {
            final physical = _fields.first + '\x1f' + safeRaw;
            db.execute('UPDATE notes SET flds=?', [physical]);
            expect(
              db
                  .select(
                    "SELECT typeof(flds),hex(CAST(flds AS BLOB)) FROM notes",
                  )
                  .single
                  .values,
              ['text', _sqlHexText(physical)],
            );
          });
          await target.success(sources.package(safe), safe, sources);
          expect(target.storage.editorNormalizesNoteText, normalize);
        }, normalize: normalize);
      },
    );
  }

  test(
    'A17-05 legacy rejects strict typed JSON and unknown stock semantics',
    () async {
      await run((target) async {
        for (final (label, message, mutate)
            in <(String, String, void Function(Database))>[
              (
                'invalid typed mid',
                'invalid column values',
                (db) => db.execute("UPDATE notes SET mid='not-an-id'"),
              ),
              (
                'model wide ID mismatch',
                'invalid model ID',
                (db) {
                  final m = _models(db);
                  final model = m.values.single as Map<String, dynamic>;
                  db.execute('UPDATE col SET models=?', [
                    jsonEncode({
                      '9007199254740993': {...model, 'id': 9007199254740992},
                    }),
                  ]);
                },
              ),
              (
                'future source card ID',
                'source note or card ID exceeds tomorrow',
                (db) {
                  db.execute('UPDATE cards SET id=?', [
                    DateTime.now().millisecondsSinceEpoch + 172800000,
                  ]);
                },
              ),
              (
                'invalid UTF-8 model',
                'invalid UTF-8',
                (db) => db.execute("UPDATE col SET models=CAST(x'ff' AS TEXT)"),
              ),
              (
                'source view',
                'unsafe schema',
                (db) => db.execute(
                  'CREATE VIEW unsafe_input AS SELECT id FROM notes',
                ),
              ),
              (
                'source generated column',
                'unsafe schema',
                (db) => db.execute(
                  'ALTER TABLE notes ADD COLUMN generated INTEGER GENERATED ALWAYS AS (mid) VIRTUAL',
                ),
              ),
              (
                'unknown model behavior',
                'unsupported Basic model configuration',
                (db) {
                  final m = _models(db);
                  (m.values.single as Map<String, dynamic>)['unknownBehavior'] =
                      true;
                  db.execute('UPDATE col SET models=?', [jsonEncode(m)]);
                },
              ),
              (
                'template override',
                'unsupported Basic template configuration',
                (db) {
                  final m = _models(db);
                  (((m.values.single as Map<String, dynamic>)['tmpls'] as List)
                              .single
                          as Map<String, dynamic>)['did'] =
                      1;
                  db.execute('UPDATE col SET models=?', [jsonEncode(m)]);
                },
              ),
              (
                'hidden field',
                'unsupported Basic field configuration',
                (db) {
                  final m = _models(db);
                  (((m.values.single as Map<String, dynamic>)['flds'] as List)
                              .first
                          as Map<String, dynamic>)['excludeFromSearch'] =
                      true;
                  db.execute('UPDATE col SET models=?', [jsonEncode(m)]);
                },
              ),
              (
                'unknown source preset',
                'unsupported source preset',
                (db) {
                  final m =
                      jsonDecode(
                            db
                                    .select('SELECT dconf FROM col')
                                    .single
                                    .columnAt(0)
                                as String,
                          )
                          as Map<String, dynamic>;
                  (m['1'] as Map<String, dynamic>)['unknownBehavior'] = true;
                  db.execute('UPDATE col SET dconf=?', [jsonEncode(m)]);
                },
              ),
            ]) {
          final source = await sources.mutate(label, mutate);
          await target.reject(
            sources.package(source),
            primary: source,
            matcher: _rejected('Legacy APKG: $message.'),
          );
        }
        await target.replayAndRecover(sources);
      });
    },
  );

  test(
    'A17-05 Legacy2 existing native media capability still rejects before writes',
    () async {
      await run((target) async {
        final package = ApkgPackageBuilder.build(
          collectionDatabase: sources.legacy,
          compatibilityDatabase: sources.sentinel,
          legacy: true,
          mediaFiles: {
            'control.bin': Uint8List.fromList([99, 98]),
          },
        );
        await target.reject(
          package,
          primary: sources.legacy,
          matcher: isA<PortableIoUnsupported>().having(
            (e) => e.capability,
            'capability',
            'atomic collection media import',
          ),
        );
        await target.replayAndRecover(sources);
      });
    },
  );

  for (final occupied in [true, false]) {
    test(
      'A17-05 queued import preserves actual competing ' +
          (occupied ? 'target occupancy' : 'global GUID'),
      () async {
        await run((target) async {
          await target.queueRace(
            sources,
            () async {
              final note = Note(
                notetypeId: await _basic(target.storage),
                guid: occupied ? 'competing-real-guid' : _guid,
                fields: ['competing question', 'competing answer'],
                tags: ['competitor'],
              );
              expect(
                await target.storage.runUndoableCollectionOperation(
                  label: 'Competing real note add',
                  apply: () async {
                    expect(
                      (await target.storage.addNoteToDeck(
                        note,
                        occupied ? target.deckId : target.otherId,
                      )).generatedCardCount,
                      1,
                    );
                  },
                ),
                isTrue,
              );
              expect(note.id, isNot(Int64.ZERO));
            },
            _legacyGuardMessage[occupied
                ? _LegacyGuard.occupiedTarget
                : _LegacyGuard.destinationGuid]!,
          );
        });
      },
    );
  }

  test('A17-05 queued import cannot use deleted selected target', () async {
    await run((target) async {
      await target.queueRace(sources, () async {
        await target.storage.removeDeckAndChildren(target.deckId);
      }, 'Legacy APKG: destination deck or catalog changed.');
    });
  });

  test(
    'A17-05 queued import cannot use changed real destination preset',
    () async {
      await run((target) async {
        await target.queueRace(sources, () async {
          await target.storage.updateDeckOptions(
            target.deckId,
            newPerDay: 21,
            reviewsPerDay: 200,
            questionActionCode: 0,
            answerActionCode: 0,
            secondsToShowQuestion: 0,
            secondsToShowAnswer: 0,
            waitForAudio: true,
          );
        }, 'Legacy APKG: destination deck or catalog changed.');
      });
    },
  );

  for (final override in [false, true]) {
    test(
      'A17-05 queued import cannot use changed Basic ' +
          (override ? 'template override' : 'catalog wire'),
      () async {
        await run((target) async {
          await target.queueRace(sources, () async {
            final expected = (await target.storage.getNotetypesByIds([
              NotetypeId(await _basic(target.storage)),
            ])).single;
            final edited = Notetype.fromProto(expected.toProto().deepCopy());
            if (override) {
              edited.templates.single.config.targetDeckId = target.otherId;
            } else {
              edited.config.css =
                  '/* actual competing template CSS */' + edited.config.css;
            }
            expect(
              await target.storage.updateNotetypeTemplateFormats(
                expected: expected,
                edited: edited,
              ),
              isTrue,
            );
          }, 'Legacy APKG: destination deck or catalog changed.');
        });
      },
    );
  }

  test(
    'A17-05 late actual SQLite reject rolls back first note and card with history',
    () async {
      await run((target) async {
        final source = await sources.twoNotes();
        final package = sources.package(source);
        final oldMaxNote =
            target.db.select('SELECT max(id) FROM notes').single.columnAt(0)
                as int;
        final oldMaxCard =
            target.db.select('SELECT max(id) FROM cards').single.columnAt(0)
                as int;
        target.db.execute(
          "CREATE TEMP TRIGGER reject_second_legacy BEFORE INSERT ON main.notes "
          "WHEN NEW.guid='a1705-second-source' BEGIN SELECT RAISE(ABORT,'A17-05 second note rejected'); END",
        );
        final updates = <SqliteUpdate>[];
        final subscription = target.db.updatesSync.listen(updates.add);
        try {
          await target.reject(
            package,
            primary: source,
            matcher: isA<SqliteException>().having(
              (e) => e.message,
              'message',
              contains('A17-05 second note rejected'),
            ),
          );
          expect(
            updates
                .where(
                  (u) =>
                      u.kind == SqliteUpdateKind.insert &&
                      (u.tableName == 'notes' || u.tableName == 'cards'),
                )
                .map((u) => [u.tableName, u.rowId]),
            [
              ['notes', oldMaxNote + 1],
              ['cards', oldMaxCard + 1],
            ],
          );
        } finally {
          await subscription.cancel();
          target.db.execute('DROP TRIGGER temp.reject_second_legacy');
        }
        await target.replayAndRecover(sources);
      });
    },
  );

  test(
    'A17-05 actual postcommit flush failure retains one imported note and rejects explicit retry',
    () async {
      await run((target) async {
        final package = sources.package(sources.legacy);
        // Same existing full physical success oracle, except the returned result
        // must be committed-flush-unconfirmed; never replay inside the importer.
        await target.success(
          package,
          sources.legacy,
          sources,
          expectCommittedFlush: true,
        );
        target.baseline = _raw(target.db);
        target.history = _history(target.storage);
        await target.rejectLegacy(
          package,
          sources.legacy,
          _LegacyGuard.occupiedTarget,
        );
        await target.coldFailure();
      });
    },
  );

  test(
    'A17-05 closing original queued owner cannot touch actual distinct same-ID copy',
    () async {
      await run((target) async {
        await target.closeRace(sources);
      });
    },
  );

  test(
    'A17-05 actual active transaction at entry refuses legacy without touching competitor',
    () async {
      await run((target) async {
        await target.activeTransactionReject(sources);
      });
    },
  );

  for (final countNotes in [true, false]) {
    test(
      'A17-05 legacy bounded source rejects ${countNotes ? '100001 notes' : '200001 cards'}',
      () async {
        await run((target) async {
          late File countFile;
          final source = await sources.mutate('oversized-row-count', (db) {
            if (countNotes) {
              db.execute(
                "WITH RECURSIVE numbers(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM numbers WHERE n<100000) "
                "INSERT INTO notes(id,guid,mid,mod,usn,tags,flds,sfld,csum,flags,data) "
                "SELECT original.id+n,'bulk-'||n,mid,mod,usn,tags,flds,sfld,csum,flags,data "
                "FROM numbers CROSS JOIN (SELECT * FROM notes LIMIT 1) original",
              );
              expect(
                db.select('SELECT count(*) FROM notes').single.columnAt(0),
                100001,
              );
            } else {
              db.execute(
                "WITH RECURSIVE numbers(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM numbers WHERE n<200000) "
                "INSERT INTO cards(id,nid,did,ord,mod,usn,type,queue,due,ivl,factor,reps,lapses,left,odue,odid,flags,data) "
                "SELECT id+n,nid,did,ord,mod,usn,type,queue,due,ivl,factor,reps,lapses,left,odue,odid,flags,data "
                "FROM numbers CROSS JOIN (SELECT * FROM cards LIMIT 1) original",
              );
              expect(
                db.select('SELECT count(*) FROM cards').single.columnAt(0),
                200001,
              );
            }
          }, scenarioOnly: (file) => countFile = file);
          // Actual source sizes must fit both product limit and this disposable
          // fixture's local budget. No repeated ZIP encode or suite-wide byte cache.
          expect(source.length, lessThanOrEqualTo(32 * 1024 * 1024));
          expect(source.length, lessThanOrEqualTo(maxLocalApkgBytes));
          final package = sources.package(source);
          expect(package.length, lessThanOrEqualTo(maxLocalApkgBytes));
          await target.rejectLegacy(
            package,
            source,
            countNotes ? _LegacyGuard.noteCount : _LegacyGuard.cardCount,
          );
          await target.replayAndRecover(sources);
          expect(await countFile.readAsBytes(), source);
          _noSidecars(countFile.path);
        });
      },
    );
  }
}

Map<String, dynamic> _models(Database db) =>
    jsonDecode(db.select('SELECT models FROM col').single.columnAt(0) as String)
        as Map<String, dynamic>;

Uint8List _replaceEntries(
  Uint8List package,
  Map<String, List<int>> replacement, {
  List<ArchiveFile> added = const [],
}) {
  final original = ZipDecoder().decodeBytes(package);
  final archive = Archive();
  for (final file in original.files) {
    archive.addFile(
      ArchiveFile.bytes(
        file.name,
        replacement[file.name] ?? (file.content as List<int>),
      ),
    );
  }
  for (final file in added) {
    archive.addFile(file);
  }
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

// Independently verify the actual zero-size ZIP member, rather than relying
// on an encoder that might omit it. No forged local header or skipped entry.
void _assertEmptyZipMember(Uint8List zip, String name) {
  final b = ByteData.sublistView(zip);
  final eocd = zip.length - 22;
  expect(b.getUint32(eocd, Endian.little), 0x06054b50);
  final entries = b.getUint16(eocd + 10, Endian.little);
  var cursor = b.getUint32(eocd + 16, Endian.little);
  var matched = 0;
  for (var i = 0; i < entries; i++) {
    expect(b.getUint32(cursor, Endian.little), 0x02014b50);
    final n = b.getUint16(cursor + 28, Endian.little);
    final extra = b.getUint16(cursor + 30, Endian.little);
    final comment = b.getUint16(cursor + 32, Endian.little);
    final member = utf8.decode(zip.sublist(cursor + 46, cursor + 46 + n));
    if (member == name) {
      matched++;
      final local = b.getUint32(cursor + 42, Endian.little);
      expect(b.getUint32(local, Endian.little), 0x04034b50);
      final method = b.getUint16(cursor + 10, Endian.little);
      expect(method, anyOf(0, 8));
      expect(b.getUint16(local + 8, Endian.little), method);
      expect(b.getUint16(cursor + 8, Endian.little) & 9, 0);
      expect(
        b.getUint16(local + 6, Endian.little),
        b.getUint16(cursor + 8, Endian.little),
      );
      expect(b.getUint32(cursor + 16, Endian.little), 0);
      expect(b.getUint32(local + 14, Endian.little), 0);
      expect(b.getUint32(cursor + 24, Endian.little), 0);
      expect(b.getUint32(local + 22, Endian.little), 0);
      expect(
        b.getUint32(local + 18, Endian.little),
        b.getUint32(cursor + 20, Endian.little),
      );
      if (method == 0) expect(b.getUint32(local + 18, Endian.little), 0);
      final localName = b.getUint16(local + 26, Endian.little);
      expect(
        utf8.decode(zip.sublist(local + 30, local + 30 + localName)),
        name,
      );
    }
    cursor += 46 + n + extra + comment;
  }
  expect(matched, 1);
  final decoded = ZipDecoder().decodeBytes(zip);
  final files = decoded.files.where((f) => f.name == name).toList();
  expect(files, hasLength(1));
  expect(files.single.content, isEmpty);
}

String _hex(List<int> b) =>
    b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
List<String> _rawTable(Database db, String table) {
  final names = db
      .select('PRAGMA table_info($table)')
      .map((r) => r['name'] as String)
      .toList();
  final select = <String>[];
  for (final n in names) {
    expect(n, matches(RegExp(r'^[a-zA-Z_][a-zA-Z_0-9]*$')));
    final q = '"$n"';
    select.add('typeof($q)');
    select.add(
      "CASE WHEN typeof($q) IN ('text','blob') THEN hex($q) ELSE $q END",
    );
  }
  return db
      .select('SELECT ${select.join(',')} FROM $table NOT INDEXED')
      .map(
        (row) => jsonEncode([
          for (var i = 0; i < names.length; i++)
            [
              names[i],
              row.columnAt(i * 2),
              if (row.columnAt(i * 2) == 'real')
                _hex(
                  (ByteData(8)
                        ..setFloat64(0, row.columnAt(i * 2 + 1) as double))
                      .buffer
                      .asUint8List(),
                )
              else if (row.columnAt(i * 2) == 'integer')
                row.columnAt(i * 2 + 1).toString()
              else
                row.columnAt(i * 2 + 1),
            ],
        ]),
      )
      .toList()
    ..sort();
}

Map<String, Object> _raw(Database db) => {
  'schema': db
      .select(
        'SELECT type,name,tbl_name,sql FROM sqlite_schema ORDER BY type,name,tbl_name',
      )
      .map((r) => r.values.toList())
      .toList(),
  for (final table in _tables) table: _rawTable(db, table),
};
String _sqlHexText(String value) => _hex(utf8.encode(value)).toUpperCase();

Map<String, String> _configByKey(List<String> rows) {
  final result = <String, String>{};
  for (final row in rows) {
    final cells = jsonDecode(row) as List;
    final key =
        cells.singleWhere((c) => (c[0] as String).toLowerCase() == 'key')
            as List;
    expect(key[1], 'text');
    expect(result.containsKey(key[2]), isFalse);
    result[key[2] as String] = row;
  }
  return result;
}

List<String> _expectedImportConfig(
  List<String> before,
  Map<String, String> values,
  int nowSecs,
) {
  final expected = _configByKey(before);
  for (final entry in values.entries) {
    final key = _sqlHexText(entry.key);
    final value = _sqlHexText(entry.value);
    final old = expected[key];
    if (old != null) {
      final cells = jsonDecode(old) as List;
      final val = cells.singleWhere((cell) => cell[0] == 'val') as List;
      expect(val[1], 'blob');
      if (val[2] == value)
        continue; // _setOperationConfig really preserves this entire old row.
    }
    expected[key] = jsonEncode([
      ['KEY', 'text', key],
      ['usn', 'integer', '-1'],
      ['mtime_secs', 'integer', nowSecs.toString()],
      ['val', 'blob', value],
    ]);
  }
  return expected.values.toList()..sort();
}

Object? _freeze(Object? v) => v is List
    ? List<Object?>.unmodifiable(v.map(_freeze))
    : v is Map
    ? Map<Object?, Object?>.unmodifiable({
        for (final e in v.entries) _freeze(e.key): _freeze(e.value),
      })
    : v;
Object _history(CollectionSqliteStorage s) => _freeze([
  s.canUndoCollectionOperation,
  s.canRedoCollectionOperation,
  s.collectionUndoLabel,
  s.collectionRedoLabel,
  s.collectionUndoGeneration,
  s.collectionUndoLastStep,
  s.collectionUndoHasEntryAtCurrentGeneration,
  for (final list in [s.collectionUndoChanges, s.collectionRedoChanges])
    [
      for (final c in list)
        [c.kind, c.variant, c.table, c.columns, c.operation, c.before, c.after],
    ],
])!;
Future<void> _initialize(
  CollectionSqliteStorage storage,
  DateTime clock,
) async {
  var next = BigInt.one;
  BigInt random() => next += BigInt.one;
  await openOrCreateCollection(
    storage,
    CollectionSqliteInitializationCallbacks(
      storage: storage,
      text: _Text(),
      migrations: CollectionSqliteMigrationCallbacks(
        storage: storage,
        randomU64: random,
      ),
      localMinutesWest: (_) => 0,
      randomU64: random,
      clock: () => clock,
    ),
    serverMode: false,
  );
}

Future<Int64> _basic(CollectionSqliteStorage storage) async =>
    (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).singleWhere((t) => t.name == 'Basic').id.value;

final class _Sources {
  _Sources(this.root);
  final Directory root;
  late Uint8List current;
  late Uint8List legacy;
  late Uint8List sentinel;
  late Int64 sourceId;
  final originals = <String, Uint8List>{};
  int serial = 0;

  static Future<_Sources> create() async {
    final s = _Sources(await Directory.systemTemp.createTemp('anki-a1705-'));
    try {
      final p = await s._trusted('source', _guid, _fields);
      s.current = p.$1;
      s.sourceId = p.$2;
      s.legacy = await s._trustedDowngrade('legacy-primary', s.current);
      final dummy = await s._trusted('sentinel', _sentinelGuid, [
        'sentinel question',
        'sentinel answer',
      ]);
      s.sentinel = await s._trustedDowngrade('compat-sentinel', dummy.$1);
      expect(s.legacy, isNot(s.sentinel));
      await s.verifyOriginals();
      return s;
    } catch (error, stack) {
      stderr.writeln('A17-05 retained trusted fixture: ${s.root.path}');
      Error.throwWithStackTrace(error, stack);
    }
  }

  Future<(Uint8List, Int64)> _trusted(
    String label,
    String guid,
    List<String> fields,
  ) async {
    final file = File('${root.path}/$label.source.db');
    final s = await CollectionSqliteStorage.open(
      driver: nativeCollectionSqliteDriver(),
      location: file.path,
      nowMillis: () => _sourceClock.millisecondsSinceEpoch,
    );
    late Uint8List primary;
    late Int64 id;
    try {
      await _initialize(s, _sourceClock);
      final deck = await s.getOrCreateNormalDeck('Source');
      final note = Note(
        notetypeId: await _basic(s),
        guid: guid,
        fields: fields,
        tags: ['scope'],
      );
      expect((await s.addNoteToDeck(note, deck.id)).generatedCardCount, 1);
      id = note.id;
      final bytes = await s.exportApkg(
        limit: ApkgExportLimit(deckId: deck.id),
        options: const ApkgExportOptions(withMedia: false),
      );
      // Always select the actual schema18 primary, never collection.anki2.
      primary = decodeApkg(bytes).collectionDatabase;
    } finally {
      await s.close();
    }
    originals[file.path] = await file.readAsBytes();
    final primaryFile = File('${root.path}/$label.primary18.db');
    await primaryFile.writeAsBytes(primary);
    originals[primaryFile.path] = Uint8List.fromList(primary);
    final db = sqlite3.open(primaryFile.path, mode: OpenMode.readOnly);
    try {
      registerUnicaseCollation(db);
      expect(db.select('PRAGMA quick_check').single.columnAt(0), 'ok');
      expect(db.select('SELECT ver FROM col').single.columnAt(0), 18);
      expect(db.select('SELECT guid FROM notes').single.columnAt(0), guid);
      expect(db.select('SELECT count(*) FROM notetypes').single.columnAt(0), 1);
      expect(db.select('SELECT type,queue,odid FROM cards').single.values, [
        0,
        0,
        0,
      ]);
      expect(db.select('SELECT count(*) FROM revlog').single.columnAt(0), 0);
    } finally {
      db.close();
    }
    return (primary, id);
  }

  Future<Uint8List> _trustedDowngrade(String label, Uint8List primary) async {
    // A real schema11 primary is generated from our own trusted stock data,
    // never from the compatibility entry or an untrusted input database.
    final file = File('${root.path}/$label.db');
    await file.writeAsBytes(primary);
    final s = await CollectionSqliteStorage.open(
      driver: nativeCollectionSqliteDriver(),
      location: file.path,
      nowMillis: () => _sourceClock.millisecondsSinceEpoch,
    );
    var next = BigInt.one;
    try {
      expect(await s.queryInt('SELECT ver FROM col'), 18);
      await s.close(
        desiredVersion: 11,
        callbacks: CollectionSqliteMigrationCallbacks(
          storage: s,
          randomU64: () => next += BigInt.one,
        ),
      );
    } finally {
      await s.close();
    }
    final b = await file.readAsBytes();
    originals[file.path] = Uint8List.fromList(b);
    final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
    try {
      registerUnicaseCollation(db);
      expect(db.select('PRAGMA quick_check').single.columnAt(0), 'ok');
      expect(db.select('SELECT ver FROM col').single.columnAt(0), 11);
      expect(
        db.select("SELECT name FROM sqlite_schema WHERE name='notetypes'"),
        isEmpty,
      );
      final model = _models(db).values.single as Map<String, dynamic>;
      expect(model['name'], 'Basic');
      expect(model['type'], 0);
      expect((model['flds'] as List).map((x) => [x['ord'], x['name']]), [
        [0, 'Front'],
        [1, 'Back'],
      ]);
      expect(
        (model['tmpls'] as List).map(
          (x) => [x['ord'], x['name'], x['qfmt'], x['afmt']],
        ),
        [
          [
            0,
            'Card 1',
            '{{Front}}',
            '{{FrontSide}}\n\n<hr id=answer>\n\n{{Back}}',
          ],
        ],
      );
      expect(db.select('SELECT type,queue,odid FROM cards').single.values, [
        0,
        0,
        0,
      ]);
      expect(db.select('SELECT count(*) FROM revlog').single.columnAt(0), 0);
    } finally {
      db.close();
    }
    _noSidecars(file.path);
    return b;
  }

  Uint8List package(Uint8List primary, {bool legacy = true}) =>
      ApkgPackageBuilder.build(
        collectionDatabase: primary,
        compatibilityDatabase: sentinel,
        legacy: legacy,
      );

  Future<Uint8List> mutate(
    String label,
    void Function(Database) change, {
    Uint8List? from,
    void Function(File)? scenarioOnly,
  }) async {
    final path = '${root.path}/fault-${serial++}.db';
    final original = from ?? legacy;
    final file = await File(path).writeAsBytes(original);
    final db = sqlite3.open(path);
    try {
      registerUnicaseCollation(db);
      expect(
        db.select('PRAGMA journal_mode=delete').single.columnAt(0),
        'delete',
      );
      change(db);
    } finally {
      db.close();
    }
    _noSidecars(path);
    final b = await file.readAsBytes();
    expect(b, isNot(original), reason: label);
    if (scenarioOnly == null) {
      originals[path] = Uint8List.fromList(b);
    } else {
      scenarioOnly(file);
    }
    return b;
  }

  // Core-source-derived shape, NOT a Core-produced package. Pinned
  // sqlite.rs + config/schema11.rs initialize all values, stock.rs adds the
  // first type id, export.rs sets creationOffset; normal deck Option serde
  // outputs null, and Rust f32 serde emits shortest decimal representations.
  Future<Uint8List> coreShape({bool registry = false}) => mutate(
    'core-source-derived legacy shape',
    (db) {
      final conf = {
        'activeDecks': [1],
        'curDeck': 1,
        'newSpread': 0,
        'collapseTime': 1200,
        'timeLim': 0,
        'estTimes': true,
        'dueCounts': true,
        'curModel': 1777636800123,
        'nextPos': 1,
        'sortType': 'noteFld',
        'sortBackwards': false,
        'addToCur': true,
        'dayLearnFirst': false,
        'schedVer': 2,
        'creationOffset': -480,
        'sched2021': true,
      };
      final decks =
          jsonDecode(
                db.select('SELECT decks FROM col').single.columnAt(0) as String,
              )
              as Map<String, dynamic>;
      final source = decks.values.single as Map<String, dynamic>;
      const optional = [
        'reviewLimit',
        'newLimit',
        'reviewLimitToday',
        'newLimitToday',
        'desiredRetention',
      ];
      for (final key in optional) {
        source[key] = null;
      }
      decks['1'] = {...source, 'id': 1, 'name': 'Default'};
      final presets =
          jsonDecode(
                db.select('SELECT dconf FROM col').single.columnAt(0) as String,
              )
              as Map<String, dynamic>;
      final preset = presets['1'] as Map<String, dynamic>;
      final rev = preset['rev'] as Map<String, dynamic>;
      rev['ease4'] = 1.3;
      rev['hardFactor'] = 1.2;
      preset['desiredRetention'] = 0.9;
      preset['sm2Retention'] = 0.9;
      db.execute('UPDATE col SET conf=?,decks=?,dconf=?,tags=?', [
        jsonEncode(conf), jsonEncode(decks), jsonEncode(presets),
        // insert_data uses storage.add_or_update_note and does not register
        // tags. Separate optional registry scenario exercises typed maps, and
        // registry-only must not be imported.
        jsonEncode(registry ? {'scope': 0, 'registry-only': -1} : {}),
      ]);
      db.execute("UPDATE cards SET data='{}'");
      expect(db.select('SELECT count(*) FROM cards').single.columnAt(0), 1);
      expect(decks.keys.length, 2);
      final read = jsonDecode(
        db.select('SELECT conf FROM col').single.columnAt(0) as String,
      );
      expect(read, conf);
      expect(db.select('SELECT data FROM cards').single.columnAt(0), '{}');
    },
  );

  Future<Uint8List> twoNotes() => mutate('two-valid-notes', (db) {
    db.execute(
      'INSERT INTO notes(id,guid,mid,mod,usn,tags,flds,sfld,csum,flags,data) '
      'SELECT id+1,?,mid,mod,usn,tags,flds,sfld,csum,flags,data FROM notes',
      ['a1705-second-source'],
    );
    db.execute(
      'INSERT INTO cards(id,nid,did,ord,mod,usn,type,queue,due,ivl,factor,reps,lapses,left,odue,odid,flags,data) '
      'SELECT id+1,nid+1,did,ord,mod,usn,type,queue,due+1,ivl,factor,reps,lapses,left,odue,odid,flags,data FROM cards',
    );
    expect(
      db.select('SELECT guid FROM notes ORDER BY id').map((r) => r.columnAt(0)),
      [_guid, 'a1705-second-source'],
    );
    expect(db.select('SELECT count(*) FROM cards').single.columnAt(0), 2);
  });

  Future<void> verifyOriginals() async {
    for (final entry in originals.entries) {
      expect(
        await File(entry.key).readAsBytes(),
        entry.value,
        reason: entry.key,
      );
    }
  }
}

void _noSidecars(String path) {
  for (final suffix in ['-wal', '-shm', '-journal']) {
    expect(
      FileSystemEntity.typeSync('$path$suffix', followLinks: false),
      FileSystemEntityType.notFound,
      reason: 'unexpected snapshot sidecar $suffix',
    );
  }
}

final class _HeldEvent {
  final entered = Completer<void>();
  final release = Completer<void>();
  final returned = Completer<void>();
  Future<void> hold() async {
    entered.complete();
    await release.future;
    returned.complete();
  }

  void finish() {
    if (!release.isCompleted) release.complete();
  }
}

final class _Target {
  _Target(
    this.root, {
    required this.occupied,
    required this.existingGuidOutsideTarget,
  });
  final Directory root;
  final bool occupied, existingGuidOutsideTarget;
  Directory get media => Directory('${root.path}/media');
  String get path => '${root.path}/destination.anki2';
  late CollectionSqliteStorage storage;
  late Database db;
  bool opened = false;
  late Int64 deckId, otherId;
  late Map<String, Object> baseline, priorPositive;
  late Object history;
  late DateTime mediaTime;
  final received = <Uint8List>[];
  final snapshotIntegrity = <bool>[];
  int readSerial = 0;
  _HeldEvent? readGate, flushGate;
  bool failNextCommittedFlush = false;

  Future<void> _open() async {
    final native = nativeCollectionSqliteDriver(
      mediaStorage: DirectoryCollectionMediaStorage(media),
    );
    // Real native target DB and real directory media. Only the test supplies
    // the optional isolated reader; native driver capability stays unchanged.
    final driver = CollectionSqliteDriver(
      openDatabase: native.openDatabase,
      flush: () async {
        await native.flush?.call();
        if (flushGate != null && db.autocommit) {
          final gate = flushGate!;
          flushGate = null;
          await gate.hold();
        }
        if (failNextCommittedFlush && db.autocommit) {
          failNextCommittedFlush = false;
          throw StateError('A17-05 test-only post-commit flush response');
        }
      },
      snapshot: native.snapshot,
      exportFromSnapshot: native.exportFromSnapshot,
      mediaStorage: native.mediaStorage,
      verifyCustomStudyPhysicalFile: native.verifyCustomStudyPhysicalFile,
      close: native.close,
      closeDriverOnStorageClose: native.closeDriverOnStorageClose,
      readOnlySnapshot: <T>(bytes, read) async {
        final original = Uint8List.fromList(bytes);
        received.add(original);
        final dir = await root.createTemp('read-${readSerial++}-');
        final file = await File(
          '${dir.path}/actual-decoded-primary.db',
        ).writeAsBytes(bytes);
        _noSidecars(file.path);
        final isolated = sqlite3.open(file.path, mode: OpenMode.readOnly);
        var safe = false;
        try {
          isolated.execute('PRAGMA trusted_schema=OFF');
          isolated.execute('PRAGMA query_only=ON');
          expect(
            isolated.select('PRAGMA trusted_schema').single.columnAt(0),
            0,
          );
          expect(isolated.select('PRAGMA query_only').single.columnAt(0), 1);
          final mains = isolated
              .select('PRAGMA database_list')
              .where((row) => row['name'] == 'main')
              .toList();
          expect(mains, hasLength(1));
          expect(
            FileSystemEntity.identicalSync(
              mains.single['file'] as String,
              file.path,
            ),
            isTrue,
          );
          expect(
            isolated
                .select('PRAGMA database_list')
                .where((row) => row['name'] != 'main' && row['name'] != 'temp'),
            isEmpty,
          );
          safe = true;
          // Never execute source DDL, migrate or openOrCreate this database.
          // The production importer, not this callback, validates its catalog.
          return await read(isolated);
        } finally {
          isolated.close();
          final after = await file.readAsBytes();
          var intact = after.length == original.length;
          for (var i = 0; intact && i < after.length; i++) {
            if (after[i] != original[i]) intact = false;
          }
          final noSidecars = ['-wal', '-shm', '-journal'].every(
            (suffix) =>
                FileSystemEntity.typeSync(
                  '${file.path}$suffix',
                  followLinks: false,
                ) ==
                FileSystemEntityType.notFound,
          );
          snapshotIntegrity.add(safe && intact && noSidecars);
          final gate = readGate;
          if (gate != null) {
            readGate = null;
            await gate.hold();
          }
        }
      },
    );
    var captured = false;
    storage = await CollectionSqliteStorage.open(
      driver: driver,
      location: path,
      nowMillis: () => _destinationClock.millisecondsSinceEpoch,
      options: CollectionSqliteOptions(
        configureConnection: (actual) {
          if (!captured) {
            db = actual as Database;
            captured = true;
          }
        },
      ),
    );
    opened = true;
    expect(captured, isTrue);
    expect(verifyNativeCustomStudyPhysicalFile(db, path), isTrue);
  }

  Future<void> seed({bool? normalize}) async {
    await media.create();
    final file = await File(
      '${media.path}/control.bin',
    ).writeAsBytes(_controlMedia);
    mediaTime = await file.lastModified();
    await _open();
    await _initialize(storage, _destinationClock);
    if (normalize != null) {
      // Genuine persistent config, set before seeding the unchanged-control
      // note and before creating the actual undo/redo baseline.
      await storage.writeCollectionConfig('normalize_note_text', normalize);
      expect(storage.readCollectionConfig('normalize_note_text'), normalize);
      expect(storage.editorNormalizesNoteText, normalize);
    }
    deckId = (await storage.getOrCreateNormalDeck('Target')).id;
    otherId = (await storage.getOrCreateNormalDeck('Other')).id;
    final note = Note(
      notetypeId: await _basic(storage),
      guid: existingGuidOutsideTarget ? _guid : 'target-control-note',
      fields: ['unrelated control', 'unchanged control'],
      tags: ['control'],
    );
    expect(
      (await storage.addNoteToDeck(
        note,
        occupied ? deckId : otherId,
      )).generatedCardCount,
      1,
    );
    await storage.extendCustomStudyLimits(otherId, newDelta: 1);
    priorPositive = _raw(db);
    await storage.undoLastCollectionOperation();
    expect(storage.canRedoCollectionOperation, isTrue);
    baseline = _raw(db);
    history = _history(storage);
    await assertUnchanged();
  }

  Future<void> close() async {
    if (opened) {
      await storage.close();
      opened = false;
    }
  }

  Future<void> assertMedia() async {
    expect((await storage.listMedia()).toSet(), {'control.bin'});
    final stream = await storage.readMedia('control.bin');
    expect(stream, isNotNull);
    final bytes = BytesBuilder();
    await for (final chunk in stream!) {
      bytes.add(chunk);
    }
    expect(bytes.takeBytes(), _controlMedia);
    final file = File('${media.path}/control.bin');
    expect(await file.readAsBytes(), _controlMedia);
    expect(await file.lastModified(), mediaTime);
  }

  Future<void> assertUnchanged() async {
    expect(db.autocommit, isTrue);
    expect(_raw(db), baseline);
    expect(_history(storage), history);
    await assertMedia();
  }

  Future<void> _verifyReceived(int before, Uint8List? primary) async {
    expect(snapshotIntegrity.length, received.length);
    expect(snapshotIntegrity.every((value) => value), isTrue);
    if (primary == null) {
      expect(received.length, before);
      return;
    }
    expect(received.length, before + 1);
    expect(
      received.last,
      primary,
      reason: 'actual decoded primary, never compat sentinel',
    );
  }

  Future<void> rejectLegacy(
    Uint8List package,
    Uint8List primary,
    _LegacyGuard guard,
  ) async {
    await reject(
      package,
      primary: primary,
      matcher: _rejected(_legacyGuardMessage[guard]!),
    );
  }

  Future<void> reject(
    Uint8List package, {
    required Uint8List? primary,
    required Matcher matcher,
  }) async {
    final before = received.length;
    final save = Uint8List.fromList(package);
    await assertUnchanged();
    await expectLater(
      storage.importApkg(package, deckId: deckId),
      throwsA(matcher),
    );
    await _verifyReceived(before, primary);
    expect(package, save);
    await assertUnchanged();
  }

  Future<void> queueRace(
    _Sources sources,
    Future<void> Function() competitor,
    String expected,
  ) async {
    // Entry capture precedes the source read; full catalog capture follows
    // the genuine read. Queue competitor first while the real lock is held.
    final read = _HeldEvent(), initial = _HeldEvent(), flush = _HeldEvent();
    readGate = read;
    final package = sources.package(sources.legacy);
    final bytes = Uint8List.fromList(package);
    final before = received.length;
    final originalBefore = baseline;
    var settled = false;
    final pending = storage
        .importApkg(package, deckId: deckId)
        .then<Object?>(
          (v) {
            settled = true;
            return v;
          },
          onError: (Object e, StackTrace _) {
            settled = true;
            return e;
          },
        );
    Future<Object?>? holding, changing;
    try {
      await read.entered.future.timeout(const Duration(seconds: 5));
      await _verifyReceived(before, sources.legacy);
      expect(_raw(db), baseline);
      expect(_history(storage), history);
      holding = storage
          .withStableMediaReferences(initial.hold)
          .then<Object?>((_) => null, onError: (Object e, StackTrace _) => e);
      await initial.entered.future.timeout(const Duration(seconds: 5));
      expect(db.autocommit, isTrue);
      flushGate = flush;
      changing = competitor().then<Object?>(
        (_) => null,
        onError: (Object e, StackTrace _) => e,
      );
      await Future<void>.delayed(Duration.zero);
      read.finish();
      await read.returned.future.timeout(const Duration(seconds: 5));
      await Future<void>.delayed(Duration.zero);
      expect(
        settled,
        isFalse,
        reason: 'actual lock queue before competing mutation',
      );
      expect(_raw(db), baseline);
      expect(_history(storage), history);
      initial.finish();
      expect(await holding.timeout(const Duration(seconds: 5)), isNull);
      await flush.entered.future.timeout(const Duration(seconds: 5));
      expect(db.autocommit, isTrue);
      // Actual committed competing mutation, still holding the same
      // production operation lock through its real flush call.
      final competingRaw = _raw(db);
      final competingHistory = _history(storage);
      expect(competingRaw, isNot(baseline));
      expect(
        settled,
        isFalse,
        reason: 'import remains queued during earlier committed flush',
      );
      expect(_raw(db), competingRaw);
      flush.finish();
      expect(await changing.timeout(const Duration(seconds: 5)), isNull);
      expect(
        await pending.timeout(const Duration(seconds: 5)),
        _rejected(expected),
      );
      expect(package, bytes);
      expect(_raw(db), competingRaw);
      expect(_history(storage), competingHistory);
      baseline = competingRaw;
      history = competingHistory;
      await assertUnchanged();
      // The rejection did not destroy the competing operation's real entry.
      expect(storage.canUndoCollectionOperation, isTrue);
      await storage.undoLastCollectionOperation();
      expect(_raw(db), originalBefore);
      expect(storage.canRedoCollectionOperation, isTrue);
      await storage.redoLastCollectionOperation();
      expect(_raw(db), competingRaw);
      history = _history(storage);
      await assertUnchanged();
      await coldFailure();
    } finally {
      read.finish();
      initial.finish();
      flush.finish();
      if (holding != null) await holding.timeout(const Duration(seconds: 5));
      if (changing != null) await changing.timeout(const Duration(seconds: 5));
      await pending.timeout(const Duration(seconds: 5));
    }
  }

  Future<void> closeRace(_Sources sources) async {
    final copy = _Target(
      await root.createTemp('independent-owner-'),
      occupied: false,
      existingGuidOutsideTarget: false,
    );
    await copy.media.create();
    final mediaFile = await File(
      copy.media.path + '/control.bin',
    ).writeAsBytes(_controlMedia);
    copy.mediaTime = await mediaFile.lastModified();
    final snapshot = await storage.createSnapshot();
    await File(copy.path).writeAsBytes(snapshot);
    copy.deckId = deckId;
    copy.otherId = otherId;
    try {
      await copy._open();
      copy.baseline = _raw(copy.db);
      copy.history = _history(copy.storage);
      expect(copy.baseline, baseline);
      expect(identical(copy.storage, storage), isFalse);
      await copy.assertUnchanged();
      final read = _HeldEvent(), held = _HeldEvent();
      readGate = read;
      final package = sources.package(sources.legacy);
      final inputBytes = Uint8List.fromList(package);
      final before = received.length;
      var settled = false;
      final pending = storage
          .importApkg(package, deckId: deckId)
          .then<Object?>(
            (v) {
              settled = true;
              return v;
            },
            onError: (Object e, StackTrace _) {
              settled = true;
              return e;
            },
          );
      Future<Object?>? holding, closing;
      try {
        await read.entered.future.timeout(const Duration(seconds: 5));
        await _verifyReceived(before, sources.legacy);
        holding = storage
            .withStableMediaReferences(held.hold)
            .then<Object?>((_) => null, onError: (Object e, StackTrace _) => e);
        await held.entered.future.timeout(const Duration(seconds: 5));
        read.finish();
        await read.returned.future.timeout(const Duration(seconds: 5));
        await Future<void>.delayed(Duration.zero);
        expect(settled, isFalse);
        closing = storage.close().then<Object?>((_) {
          opened = false;
          return null;
        }, onError: (Object e, StackTrace _) => e);
        held.finish();
        expect(await holding.timeout(const Duration(seconds: 5)), isNull);
        expect(
          await pending.timeout(const Duration(seconds: 5)),
          _rejected('Legacy APKG: destination owner or catalog changed.'),
        );
        expect(await closing.timeout(const Duration(seconds: 5)), isNull);
        final cold = sqlite3.open(path, mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(cold);
          expect(cold.select('PRAGMA quick_check').single.columnAt(0), 'ok');
          expect(_raw(cold), baseline);
        } finally {
          cold.close();
        }
        final oldMedia = File(media.path + '/control.bin');
        expect(await oldMedia.readAsBytes(), _controlMedia);
        expect(await oldMedia.lastModified(), mediaTime);
        await copy.assertUnchanged();
        expect(package, inputBytes);
        await copy.success(package, sources.legacy, sources);
      } finally {
        read.finish();
        held.finish();
        if (holding != null) await holding.timeout(const Duration(seconds: 5));
        await pending.timeout(const Duration(seconds: 5));
        if (closing != null) await closing.timeout(const Duration(seconds: 5));
      }
    } finally {
      await copy.close();
    }
  }

  Future<void> activeTransactionReject(_Sources sources) async {
    final gate = _HeldEvent();
    final before = _raw(db);
    final competitor = storage
        .runUndoableCollectionOperation(
          label: 'Competing actual transaction',
          apply: () async {
            await gate.hold();
            final note = Note(
              notetypeId: await _basic(storage),
              guid: 'actual-transaction-other',
              fields: ['transaction question', 'transaction answer'],
            );
            expect(
              (await storage.addNoteToDeck(note, otherId)).generatedCardCount,
              1,
            );
          },
        )
        .then<Object?>((v) => v, onError: (Object e, StackTrace _) => e);
    final package = sources.package(sources.legacy);
    final beforeReceived = received.length;
    try {
      await gate.entered.future.timeout(const Duration(seconds: 5));
      expect(db.autocommit, isFalse);
      await expectLater(
        storage.importApkg(package, deckId: deckId),
        throwsA(
          _rejected('Legacy APKG: destination owner or catalog changed.'),
        ),
      );
      await _verifyReceived(beforeReceived, sources.legacy);
      expect(_raw(db), before);
      expect(db.autocommit, isFalse);
    } finally {
      gate.finish();
      expect(await competitor.timeout(const Duration(seconds: 5)), isTrue);
    }
    expect(
      db.select('SELECT guid FROM notes WHERE guid=?', [
        'actual-transaction-other',
      ]),
      hasLength(1),
    );
    expect(db.select('SELECT guid FROM notes WHERE guid=?', [_guid]), isEmpty);
    final committed = _raw(db);
    expect(storage.canUndoCollectionOperation, isTrue);
    await storage.undoLastCollectionOperation();
    expect(_raw(db), before);
    expect(storage.canRedoCollectionOperation, isTrue);
    await storage.redoLastCollectionOperation();
    expect(_raw(db), committed);
    baseline = committed;
    history = _history(storage);
    await coldFailure();
  }

  Future<void> verifyHistoryReplay() async {
    await assertUnchanged();
    await storage.redoLastCollectionOperation();
    expect(_raw(db), priorPositive);
    await storage.undoLastCollectionOperation();
    expect(_raw(db), baseline);
    history = _history(storage);
    await assertUnchanged();
  }

  Future<void> coldFailure() async {
    await assertUnchanged();
    await close();
    final independent = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      registerUnicaseCollation(independent);
      expect(independent.select('PRAGMA quick_check').single.columnAt(0), 'ok');
      expect(_raw(independent), baseline);
    } finally {
      independent.close();
    }
    await _open();
    history = _history(storage); // The journal belongs to the old owner.
    await assertUnchanged();
  }

  Future<void> replayAndRecover(_Sources sources) async {
    await verifyHistoryReplay();
    await coldFailure();
    // Actual present supported schema18 recovery, independent of the proposed
    // narrow legacy projection. Rejects may never poison a subsequent import.
    await success(sources.package(sources.current), sources.current, sources);
  }

  Future<void> success(
    Uint8List package,
    Uint8List primary,
    _Sources sources, {
    bool expectCommittedFlush = false,
  }) async {
    final before = received.length;
    final save = Uint8List.fromList(package);
    await assertUnchanged();
    final nowMillis = _destinationClock.millisecondsSinceEpoch;
    final nowSecs = nowMillis ~/ 1000;
    final basicId = await _basic(storage);
    final nextPos = storage.readCollectionConfig('nextPos');
    expect(nextPos, isA<int>());
    // This fixture starts with a physical control note and card at the fixed
    // clock. Both genuine INSERTs must use the collision branch max(id)+1.
    final oldNoteMaximum =
        db.select('SELECT max(id) FROM notes').single.columnAt(0) as int;
    final oldCardMaximum =
        db.select('SELECT max(id) FROM cards').single.columnAt(0) as int;
    expect(
      db.select('SELECT id FROM notes WHERE id=?', [nowMillis]),
      hasLength(1),
    );
    expect(
      db.select('SELECT id FROM cards WHERE id=?', [nowMillis]),
      hasLength(1),
    );
    expect(db.select('SELECT tag FROM tags WHERE tag=?', ['scope']), isEmpty);
    if (expectCommittedFlush) {
      failNextCommittedFlush = true;
      await expectLater(
        storage.importApkg(package, deckId: deckId),
        throwsA(
          isA<CollectionApkgImportCommittedFlushException>().having(
            (e) => e.cause,
            'cause',
            isA<StateError>().having(
              (e) => e.message,
              'message',
              'A17-05 test-only post-commit flush response',
            ),
          ),
        ),
      );
      expect(failNextCommittedFlush, isFalse);
    } else {
      final result = await storage.importApkg(package, deckId: deckId);
      expect(
        (result.added, result.updated, result.preserved, result.media),
        (1, 0, 0, 0),
      );
    }
    await _verifyReceived(before, primary);
    expect(package, save);
    final real = db.select('SELECT id FROM notes WHERE guid=?', [_guid]).single;
    final id = Int64.parseInt(real.columnAt(0).toString());
    expect(id, isNot(Int64.ZERO));
    expect(id, isNot(sources.sourceId));
    expect(id, Int64(oldNoteMaximum + 1));
    // Fixed ASCII first field SHA-1 independently yields ec6cf0e8 first u32.
    expect(
      db
          .select(
            'SELECT id,guid,mid,mod,usn,tags,flds,sfld,csum,flags,data FROM notes WHERE id=?',
            [id.toInt()],
          )
          .single
          .values,
      [
        id.toInt(),
        _guid,
        basicId.toInt(),
        nowSecs,
        -1,
        ' scope ',
        _fields.join('\x1f'),
        _fields.first,
        0xec6cf0e8,
        0,
        '',
      ],
    );
    final note = (await storage.getNote(id))!;
    expect(note.notetypeId, await _basic(storage));
    expect(note.guid, _guid);
    expect(note.fields, _fields);
    expect(note.tags, ['scope']);
    final cards = (await storage.cardsOfNotes([id]))[id]!;
    expect(cards, hasLength(1));
    expect(cards.single.noteId, id);
    expect(cards.single.deckId, deckId);
    expect(cards.single.templateIdx, 0);
    expect(cards.single.queue, CardQueue.newCard);
    expect(cards.single.ctype, CardType.newCard);
    expect(cards.single.originalDeckId, Int64.ZERO);
    expect(cards.single.id, Int64(oldCardMaximum + 1));
    // Stock Basic generated a single ordinary card from the real Target
    // preset (stock insert order DUE). Card.newCard supplies mod/usn zero,
    // not source or destination note metadata; _cardValues keeps those.
    expect(cards.single.due, nextPos);
    expect(
      db
          .select(
            'SELECT id,nid,did,ord,mod,usn,type,queue,due,ivl,factor,reps,lapses,left,odue,odid,flags,data FROM cards WHERE id=?',
            [cards.single.id.toInt()],
          )
          .single
          .values,
      [
        oldCardMaximum + 1,
        id.toInt(),
        deckId.toInt(),
        0,
        0,
        0,
        0,
        0,
        nextPos,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        '{}',
      ],
    );
    expect(db.select('SELECT count(*) FROM revlog').single.columnAt(0), 0);
    expect(
      db
          .select('SELECT guid FROM notes ORDER BY guid')
          .map((r) => r.columnAt(0))
          .toSet(),
      {_guid, 'target-control-note'},
    );
    expect(
      db.select('SELECT 1 FROM notes WHERE guid=?', [_sentinelGuid]),
      isEmpty,
    );
    // Existing actual direct import invalidates old undo/redo on commit;
    // rejection, in contrast, was already proven to preserve the old head.
    expect(storage.canUndoCollectionOperation, isFalse);
    expect(storage.canRedoCollectionOperation, isFalse);
    await assertMedia();
    final after = _raw(db);
    final oldTags = baseline['tags'] as List<String>;
    final expectedTags = [
      ...oldTags,
      jsonEncode([
        ['tag', 'text', _sqlHexText('scope')],
        ['usn', 'integer', '-1'],
        ['collapsed', 'integer', '1'],
        ['config', 'null', null],
      ]),
    ]..sort();
    expect(after['tags'], expectedTags);
    expect(
      after['config'],
      _expectedImportConfig(baseline['config'] as List<String>, {
        'nextPos': jsonEncode(((nextPos as int) + 1) & 0xffffffff),
        '_nt_${basicId}_lastDeck': deckId.toString(),
        '_deck_${deckId}_lastNotetype': basicId.toString(),
        'curModel': basicId.toString(),
      }, nowSecs),
    );
    final oldCol = baseline['col'] as List<String>;
    expect(oldCol, hasLength(1));
    final cells = jsonDecode(oldCol.single) as List;
    expect(cells.where((c) => c[0] == 'mod'), hasLength(1));
    final expectedCol = jsonEncode([
      for (final cell in cells)
        if (cell[0] == 'mod')
          ['mod', 'integer', nowMillis.toString()]
        else
          cell,
    ]);
    expect(after['col'], [expectedCol]);
    for (final table in [
      'schema',
      'notetypes',
      'fields',
      'templates',
      'deck_config',
      'decks',
      'revlog',
      'graves',
    ]) {
      expect(after[table], baseline[table], reason: 'unrelated $table');
    }
    for (final table in ['notes', 'cards']) {
      final beforeRows = baseline[table] as List<String>;
      final afterRows = after[table] as List<String>;
      expect(
        afterRows,
        containsAll(beforeRows),
        reason: 'original $table rows unchanged',
      );
      expect(afterRows.length, beforeRows.length + 1);
    }
    await close();
    final independent = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      registerUnicaseCollation(independent);
      expect(independent.select('PRAGMA quick_check').single.columnAt(0), 'ok');
      expect(_raw(independent), after);
    } finally {
      independent.close();
    }
    await _open();
    expect(_raw(db), after);
    expect((await storage.getNote(id))!.fields, _fields);
    expect((await storage.cardsOfNotes([id]))[id]!.single.deckId, deckId);
    await assertMedia();
  }
}

final class _Text implements CollectionInitialTextProvider {
  @override
  String get defaultDeckName => 'Default';
  @override
  StockNotetypeNames get stockNotetypeNames => const StockNotetypeNames(
    basic: 'Basic',
    basicTyping: 'Basic (type answer)',
    basicReversed: 'Basic (and reversed card)',
    basicOptionalReversed: 'Basic (optional reversed card)',
    cloze: 'Cloze',
    frontField: 'Front',
    backField: 'Back',
    addReverseField: 'Add Reverse',
    textField: 'Text',
    backExtraField: 'Back Extra',
    commentsField: 'Comments',
    cardOne: 'Card 1',
    cardTwo: 'Card 2',
    imageOcclusion: 'Image Occlusion',
    occlusionsField: 'Occlusions',
    imageField: 'Image',
    headerField: 'Header',
    toggleMasks: 'Toggle Masks',
    errorLoadingImageOcclusion: 'Error loading Image Occlusion',
  );
}
