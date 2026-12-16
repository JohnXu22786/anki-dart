/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';

import 'package:path/path.dart' as paths;
import 'package:anki_backend_protocol/anki/generic.pb.dart' show Empty;
import 'package:anki_backend_protocol/anki/collection.pb.dart'
    show OpChangesWithCount;
import 'package:anki_backend_protocol/anki/media.pb.dart'
    show CheckMediaResponse, TrashMediaFilesRequest;
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphPreferences,
        GraphsRequest,
        GraphsResponse,
        GraphsResponse_Today,
        GraphsResponse_CardCounts_Counts,
        GraphsResponse_CardCounts,
        GraphsResponse_ReviewCountsAndTimes,
        GraphsResponse_ReviewCountsAndTimes_Reviews;
import 'package:anki_backend_protocol/anki/tags.pb.dart'
    show NoteIdsAndTagsRequest;
import 'package:fixnum/fixnum.dart';
import 'package:html/parser.dart' show parseFragment;
import 'package:anki_backend_models/anki_backend_models.dart'
    show RevlogEntry, RevlogReviewKind;

import 'collection_runtime.dart';

// Only the built-in setup script has no external dependencies. An edit,
// including a src attribute, makes the dependency scan inconclusive.
const _stockImageSetup = r'''
try {
    anki.imageOcclusion.setup();
} catch (exc) {
    document.getElementById("err").innerHTML = `Error loading Image Occlusion<br><br>${exc}`;
}
''';

/// Collection reports supported by the pinned Anki Core protocol.
abstract interface class StatisticsMediaProvider {
  bool get isCoreStatisticsAvailable;

  bool get isLocalStatisticsAvailable;

  bool get canModifyMedia;

  Future<GraphsResponse> loadStatisticsReport({String search, int days});

  Future<GraphPreferences> loadGraphPreferences();

  Future<void> saveGraphPreferences(GraphPreferences preferences);

  Future<MediaCheckResponse> checkMedia();

  Future<void> trashUnusedMedia(List<String> filenames);

  Future<int> tagMissingMediaNotes(List<int> noteIds, {required String tag});

  Future<void> emptyMediaTrash();

  Future<void> restoreMediaTrash();
}

/// Findings returned by Core MediaService.CheckMedia.
final class MediaCheckResponse {
  const MediaCheckResponse({
    required this.missing,
    this.uncertain = const [],
    this.moveSelected,
    this.tagLocal,
    this.restoreLocal,
    this.purge,
    this.trashNames = const [],
    required this.unused,
    required this.missingMediaNotes,
    required this.haveTrash,
    required this.report,
  });

  final Future<int> Function(String)? tagLocal;
  final Future<void> Function()? restoreLocal;
  final Future<void> Function()? purge;
  final List<String> trashNames;
  final Future<void> Function(List<String>)? moveSelected;
  final List<String> uncertain;
  final List<String> missing;
  final List<String> unused;
  final List<int> missingMediaNotes;
  final bool haveTrash;
  final String report;
}

/// Builds the read-only local report from raw note fields and the collection's
/// media directory. Dynamic expressions cannot be resolved without rendering.
MediaCheckResponse localMediaCheckResponse(
  Iterable<String> noteFields,
  Iterable<String> mediaFiles, {
  Iterable<(String, String)> templates = const [],
  Iterable<(String, String)> css = const [],
  bool haveTrash = false,
  Future<void> Function(List<String>)? moveSelected,
  Future<int> Function(String)? tagLocal,
  Future<void> Function()? restoreLocal,
  Future<void> Function()? purge,
  List<String> trashNames = const [],
}) {
  final references = <String>{};
  final uncertain = <String>{};
  var origin = '';
  var alternate = false;
  void add(String value, {bool sound = false, bool expression = false}) {
    if (!sound) value = value.replaceAll(RegExp(r'[\t\r\n]'), '').trim();
    if (value.isEmpty ||
        _isRemoteMedia(value) ||
        (!sound && value.startsWith('#'))) {
      return;
    }
    if (!sound) {
      final suffix = value.indexOf(RegExp('[?#]'));
      final expressionStart = value.indexOf(alternate ? '<%' : '{{');
      if (suffix >= 0 && (expressionStart < 0 || suffix < expressionStart)) {
        value = value.substring(0, suffix);
      }
    }
    if (value.isEmpty) return;
    if (value.contains(alternate ? '<%' : '{{') ||
        value.contains(alternate ? '%>' : '}}') ||
        expression) {
      uncertain.add(origin.isEmpty ? value : '$origin · $value');
    } else if (sound) {
      references.add(paths.posix.normalize(value));
    } else {
      _addMediaReference(references, value);
    }
  }

  // Consume comments and quoted strings as whole tokens so a literal
  // content: "url(example)" is not mistaken for a media dependency.
  final tokens = RegExp(
    r'''/\*[^]*?\*/|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\\.|\burl\(|[()]''',
    caseSensitive: false,
    dotAll: true,
  );
  void scanCss(String source) {
    // CSS identifiers can hide url() using escapes. Literal escapes inside
    // a URL argument are decoded below.
    if (RegExp(r'@import\b', caseSensitive: false).hasMatch(source)) {
      uncertain.add('$origin · @import');
    }
    if (RegExp(
      r'\b(?:image-set|image|cross-fade|paint|element)\s*\(',
      caseSensitive: false,
    ).hasMatch(source)) {
      uncertain.add('$origin · CSS image');
    }
    source = source.replaceAll(RegExp(r'\r\n?|\f'), '\n');
    var outside = 0;
    void checkSubstitution(String text) {
      if (text.contains('{{') || text.contains('<%')) {
        uncertain.add('$origin · dynamic CSS');
      }
    }

    var depth = 0;
    var start = 0;
    final argument = StringBuffer();
    for (final match in tokens.allMatches(source)) {
      final token = match[0]!.toLowerCase();
      if (depth == 0) {
        if (token.startsWith(String.fromCharCode(92))) {
          uncertain.add('$origin · escaped CSS identifier');
        }
        if (token == 'url(') {
          checkSubstitution(source.substring(outside, match.start));
          start = match.end;
          depth = 1;
        }
        continue;
      }
      if (token.startsWith('/*')) {
        argument.write(source.substring(start, match.start));
        start = match.end;
        continue;
      }
      if (token == '(' || token == 'url(') depth++;
      if (token != ')' || --depth > 0) continue;
      argument.write(source.substring(start, match.start));
      outside = match.end;
      var value = argument.toString().trim();
      argument.clear();
      final quoted =
          value.length >= 2 &&
          (value.startsWith('"') || value.startsWith("'")) &&
          value.endsWith(value[0]);
      if (quoted) {
        value = value
            .substring(1, value.length - 1)
            .replaceAllMapped(
              RegExp(r'\\(?:\r\n|[\r\n\f]|.)'),
              (match) =>
                  match[0]!.contains(RegExp(r'[\r\n\f]')) ? '' : match[0]!,
            );
      }
      add(
        value.replaceAllMapped(RegExp(r'\\(?:([a-fA-F0-9]{1,6})\s?|(.))'), (m) {
          if (m[1] == null) return m[2]!;
          final code = int.parse(m[1]!, radix: 16);
          return String.fromCharCode(
            code == 0 || code > 0x10ffff || (code >= 0xd800 && code <= 0xdfff)
                ? 0xfffd
                : code,
          );
        }),
        expression: !quoted && value.toLowerCase().contains('var('),
      );
    }
    checkSubstitution(source.substring(outside));
    if (depth != 0) uncertain.add('$origin · incomplete CSS');
  }

  for (final stylesheet in css) {
    origin = stylesheet.$1;
    scanCss(stylesheet.$2);
  }
  final notes = noteFields.indexed.expand(
    (row) => row.$2
        .split('\x1f')
        .indexed
        .map((field) => ('#${row.$1 + 1} / #${field.$1 + 1}', field.$2)),
  );
  for (final entry in notes.followedBy(templates)) {
    origin = entry.$1;
    final fields = entry.$2;
    alternate = fields.trimLeft().startsWith('{{=<% %>=}}');
    if (fields.contains('<')) {
      final dom = parseFragment(fields);
      // The fragment parser discards table-only tags outside a table.
      // A card template can supply that context after field substitution.
      final tableTags = RegExp(
        r'<(td|th|tr|tbody|thead|tfoot|caption|colgroup|col)\b',
        caseSensitive: false,
      ).allMatches(fields);
      if (tableTags.length >
          dom
              .querySelectorAll(
                "td,th,tr,tbody,thead,tfoot,caption,colgroup,col",
              )
              .length) {
        uncertain.add('$origin · table fragment');
      }
      // SVG supports nested documents, CSS paint servers and independent
      // href namespaces. Only plain image elements are scanned exhaustively.
      for (final svg in dom.querySelectorAll('svg')) {
        if (svg.querySelectorAll('*').any((e) => e.localName != 'image') ||
            [svg, ...svg.querySelectorAll('*')].any(
              (e) => e.attributes.values.any(
                (v) => v.toLowerCase().contains('url('),
              ),
            )) {
          uncertain.add('$origin · SVG');
        }
      }
      // When moves are enabled, also protect substitutions in nonstandard
      // attributes and the contents of custom elements.
      if (moveSelected != null &&
          dom
              .querySelectorAll('*')
              .any(
                (e) =>
                    e.localName!.contains('-') ||
                    e.attributes.values.any(
                      (v) => v.contains('{{') || v.contains('<%'),
                    ),
              )) {
        uncertain.add('$origin · dynamic HTML');
      }
      // Attribute substitution can construct a src that is absent from
      // both the literal template and the field parsed in isolation.
      if (RegExp(r'<(?:/?[^\s<>]*|[^>]*\s)(?:\{\{|<%)').hasMatch(fields) ||
          dom
              .querySelectorAll('*')
              .any(
                (e) =>
                    e.attributes.keys.any((a) => a.toString().contains('{{')),
              )) {
        uncertain.add('$origin · dynamic attributes');
      }
      if (dom.querySelector('iframe,object,embed,svg foreignObject') != null) {
        uncertain.add('$origin · embedded document');
      }
      for (final link in dom.querySelectorAll(
        'link[href],a[href],area[href]',
      )) {
        final href = link.attributes['href']!;
        add(href);
        if (link.localName == 'link' &&
            !_isRemoteMedia(href) &&
            !href.contains('{{') &&
            !href.contains('<%')) {
          uncertain.add('$origin · $href');
        }
      }
      if (dom.querySelector(
            '[srcdoc], [data-src], [data-srcset], [background], [imagesrcset]',
          ) !=
          null) {
        uncertain.add('$origin · HTML media');
      }
      if (dom
              .querySelectorAll('script')
              .any(
                (script) =>
                    script.attributes.isNotEmpty ||
                    script.text.trim() != _stockImageSetup.trim(),
              ) ||
          dom
              .querySelectorAll('*')
              .any(
                (element) => element.attributes.keys.any(
                  (key) => key.toString().toLowerCase().startsWith('on'),
                ),
              )) {
        uncertain.add('$origin · script');
      }
      for (final element in dom.querySelectorAll('style, [style]')) {
        if (element.localName == 'style') scanCss(element.text);
        scanCss(element.attributes['style'] ?? '');
      }
      for (final element in dom.querySelectorAll(
        'img, audio, video, source, object, image, use, iframe, embed, track, input, [src]',
      )) {
        add(
          element.attributes[element.localName == 'object' ? 'data' : 'src'] ??
              '',
        );
        if (element.localName == 'image' || element.localName == 'use') {
          final href =
              element.attributes['href'] ??
              element.attributes.entries
                  .where((entry) => entry.key.toString() == 'xlink:href')
                  .firstOrNull
                  ?.value;
          if (href != null) add(href);
        }
        if (element.localName == 'source' || element.localName == 'img') {
          // URL tokens may contain commas (in particular data URLs).
          final candidates = element.attributes['srcset'] ?? '';
          final tokens = RegExp(
            alternate ? r'(?!,)(?:<%.*?%>|\S)+' : r'(?!,)(?:\{\{.*?\}\}|\S)+',
          );
          var pos = 0;
          while (pos < candidates.length) {
            final match = tokens.allMatches(candidates, pos).firstOrNull;
            if (match == null) break;
            final token = match[0]!;
            add(token.replaceFirst(RegExp(r',+$'), ''));
            pos = match.end;
            if (!token.endsWith(',')) {
              final comma = candidates.indexOf(',', pos);
              final descriptor = candidates.substring(
                pos,
                comma < 0 ? null : comma,
              );
              if (descriptor.contains('{{') || descriptor.contains('<%')) {
                uncertain.add('$origin · dynamic srcset');
              }
              if (comma < 0) break;
              pos = comma + 1;
            }
          }
        }
        if (element.localName == 'video') {
          add(element.attributes['poster'] ?? '');
        }
      }
    }
    if (RegExp(
      r'\[(?:s|so|sou|soun|sound|v|vi|vid|vide|video|(?:sound|video):[^\]]*)?$|<(?:[a-z!%{][^<>]*)?$',
      caseSensitive: false,
    ).hasMatch(fields)) {
      uncertain.add('$origin · incomplete marker');
    }
    if (RegExp(r'\[[^:\]]*(?:\{\{|<%)').hasMatch(fields)) {
      uncertain.add('$origin · dynamic media marker');
    }
    for (final match in RegExp(
      r'\[(?:sound|video):([^\]]+)\]',
    ).allMatches(fields)) {
      add(match[1]!, sound: true);
    }
  }
  final files = mediaFiles.toSet();
  final missing = references.difference(files).toList()..sort();
  final unused = files.difference(references).toList()..sort();
  return MediaCheckResponse(
    missing: List.unmodifiable(missing),
    uncertain: List.unmodifiable(uncertain.toList()..sort()),
    unused: List.unmodifiable(unused),
    missingMediaNotes: const [],
    haveTrash: haveTrash,
    moveSelected: moveSelected,
    tagLocal: tagLocal,
    restoreLocal: restoreLocal,
    purge: purge,
    trashNames: trashNames,
    report: '',
  );
}

void _addMediaReference(Set<String> references, String raw) {
  final path = raw.trim();
  if (path.isEmpty || _isRemoteMedia(path) || path.startsWith('data:')) return;
  try {
    references.add(
      paths.posix.normalize(
        Uri.decodeComponent(
          path.replaceAllMapped(
            RegExp(r"[^\x00-\x7f]+"),
            (match) => Uri.encodeComponent(match[0]!),
          ),
        ),
      ),
    );
  } on ArgumentError {
    references.add(paths.posix.normalize(path));
  } on FormatException {
    references.add(paths.posix.normalize(path));
  }
}

bool _isRemoteMedia(String name) =>
    RegExp(r'^(?:[a-z][a-z0-9+.-]*:|//)', caseSensitive: false).hasMatch(name);

/// Calls the pinned stats and media protobuf services on the active Core
/// collection. SQLite-only and unconfigured targets fail explicitly.
final class CollectionStatisticsMediaProvider
    implements StatisticsMediaProvider {
  const CollectionStatisticsMediaProvider(this._collections);

  final CollectionRuntime _collections;

  @override
  bool get isCoreStatisticsAvailable => _collections.coreOwnsCollection;

  @override
  bool get isLocalStatisticsAvailable =>
      _collections.coreOwnsCollection ||
      (_collections.isInitialized && _collections.storage != null);

  @override
  bool get canModifyMedia =>
      _collections.coreOwnsCollection ||
      _collections.storage?.mediaTrash != null;

  static const _backendMediaServiceId = 41;
  static const _backendStatsServiceId = 43;
  static const _checkMediaMethodId = 0;
  static const _trashMediaFilesMethodId = 2;
  static const _emptyTrashMethodId = 3;
  static const _restoreTrashMethodId = 4;
  static const _graphsMethodId = 2;
  static const _getGraphPreferencesMethodId = 3;
  static const _setGraphPreferencesMethodId = 4;
  static const _backendTagsServiceId = 45;
  static const _addNoteTagsMethodId = 7;

  Future<Uint8List> _call(int serviceId, int methodId, Uint8List request) {
    if (!_collections.coreOwnsCollection) {
      return Future.error(
        UnsupportedError(
          'Statistics and Media Check require the active Anki Core collection, which is unavailable on this platform.',
        ),
      );
    }
    return _collections.runCoreServiceMethod(serviceId, methodId, request);
  }

  @override
  Future<GraphsResponse> loadStatisticsReport({
    String search = '',
    int days = 31,
  }) async {
    if (!_collections.coreOwnsCollection) {
      final storage = _collections.storage;
      if (storage == null || !_collections.isInitialized) {
        throw UnsupportedError('No active collection is available.');
      }
      final cards = await storage.statisticsCards(search);
      final now = DateTime.now();
      final nextRollover = storage.timingTodayForNow(now: now).nextDayAt;
      // Resolve the scheduled instant with its own timezone offset. The
      // current offset can differ when the next rollover crosses a DST change.
      final rolloverWallTime = DateTime.fromMillisecondsSinceEpoch(
        nextRollover * 1000,
        isUtc: true,
      ).toLocal();
      return localStatisticsReport(
        storage.revlog.getAllRevlogEntriesInCardOrder(),
        cards: cards,
        filter: search.trim().isNotEmpty,
        now: now,
        days: days,
        rollover: Duration(
          hours: rolloverWallTime.hour,
          minutes: rolloverWallTime.minute,
          seconds: rolloverWallTime.second,
        ),
      );
    }
    final bytes = await _call(
      _backendStatsServiceId,
      _graphsMethodId,
      GraphsRequest(search: search, days: days).writeToBuffer(),
    );
    return GraphsResponse.fromBuffer(bytes);
  }

  @override
  Future<GraphPreferences> loadGraphPreferences() async =>
      GraphPreferences.fromBuffer(
        await _call(
          _backendStatsServiceId,
          _getGraphPreferencesMethodId,
          Empty().writeToBuffer(),
        ),
      );

  @override
  Future<void> saveGraphPreferences(GraphPreferences preferences) async {
    await _call(
      _backendStatsServiceId,
      _setGraphPreferencesMethodId,
      preferences.writeToBuffer(),
    );
  }

  @override
  Future<MediaCheckResponse> checkMedia() async {
    if (!_collections.coreOwnsCollection) {
      final storage = _collections.storage;
      if (storage == null || !_collections.isInitialized) {
        throw UnsupportedError('No active collection is available.');
      }
      final types = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      final trash = storage.mediaTrash;
      final version = await trash?.mediaVersion();
      final media = await storage.listMedia();
      final mediaSet = media.toSet();
      final fields = storage.mediaFieldsByNote();
      final missingIds = {
        for (final entry in fields.entries)
          if (localMediaCheckResponse([
            entry.value,
          ], const []).missing.any((name) => !mediaSet.contains(name)))
            entry.key,
      };
      final cleaner = trash is CollectionMediaTrashPurge
          ? trash as CollectionMediaTrashPurge
          : null;
      final names = List<String>.unmodifiable(
        await cleaner?.trashNames() ?? const <String>[],
      );
      Future<void> validate() async {
        if (version != await trash?.mediaVersion() ||
            storage != _collections.storage ||
            !_collections.isInitialized) {
          throw StateError('Profile or media changed');
        }
      }

      return localMediaCheckResponse(
        fields.values,
        media,
        trashNames: names,
        restoreLocal: trash == null
            ? null
            : () async {
                await validate();
                if (cleaner != null && version != null) {
                  await cleaner.restoreTrashAtVersion(version);
                } else {
                  await trash.restoreTrash();
                }
              },
        purge: cleaner == null || version == null || names.isEmpty
            ? null
            : () => storage.withStableMediaReferences(() async {
                await validate();
                final fresh = await checkMedia();
                await validate();
                if (fresh.uncertain.isNotEmpty ||
                    fresh.missing.any(names.toSet().contains)) {
                  throw StateError('Restore referenced media before cleanup');
                }
                await cleaner.purgeTrash(names, version: version);
              }),
        tagLocal: missingIds.isEmpty || version == null
            ? null
            : (tag) async {
                await validate();
                var count = 0;
                await storage.runUndoableCollectionOperation(
                  operation: CollectionUndoOperation.custom,
                  label: 'Tag missing media',
                  apply: () async {
                    final current = storage.mediaFieldsByNote();
                    final seconds =
                        DateTime.now().millisecondsSinceEpoch ~/ 1000;
                    for (final id in missingIds) {
                      if (current[id] != fields[id]) {
                        throw StateError('Note changed');
                      }
                      final note = await storage.getNote(id);
                      if (note == null) throw StateError('Note removed');
                      if (note.tags.any(
                        (t) => t.toLowerCase() == tag.toLowerCase(),
                      )) {
                        continue;
                      }
                      note.tags.add(tag);
                      note.markModified(-1, mtimeSecs: seconds);
                      await storage.updateNote(note);
                      count++;
                    }
                    await validate();
                  },
                );
                return count;
              },
        haveTrash: await storage.mediaTrash?.hasTrash() ?? false,
        moveSelected: trash == null || version == null
            ? null
            : (names) async {
                await storage.withStableMediaReferences(() async {
                  await validate();
                  final refreshed = await checkMedia();
                  if (storage != _collections.storage ||
                      refreshed.uncertain.isNotEmpty ||
                      !refreshed.unused.toSet().containsAll(names)) {
                    throw StateError(
                      'Media references changed. Check media again.',
                    );
                  }
                  await trash.moveToTrash(names, version: version);
                });
              },
        css: types.map((type) => ('${type.name} / CSS', type.config.css)),
        templates: [
          for (final type in types)
            for (final t in type.templates) ...[
              ('${type.name} / ${t.name} / Q', t.config.qFormat),
              ('${type.name} / ${t.name} / A', t.config.aFormat),
              ('${type.name} / ${t.name} / Browser Q', t.config.qFormatBrowser),
              ('${type.name} / ${t.name} / Browser A', t.config.aFormatBrowser),
            ],
        ],
      );
    }
    final response = CheckMediaResponse.fromBuffer(
      await _call(
        _backendMediaServiceId,
        _checkMediaMethodId,
        Empty().writeToBuffer(),
      ),
    );
    return MediaCheckResponse(
      missing: List.unmodifiable(response.missing),
      unused: List.unmodifiable(response.unused),
      missingMediaNotes: List.unmodifiable(
        response.missingMediaNotes.map((id) => id.toInt()),
      ),
      haveTrash: response.haveTrash,
      report: response.report,
    );
  }

  @override
  Future<void> trashUnusedMedia(List<String> filenames) async {
    if (filenames.isEmpty) return;
    if (!_collections.coreOwnsCollection) {
      throw StateError('Local media moves require a current preview.');
    }
    await _call(
      _backendMediaServiceId,
      _trashMediaFilesMethodId,
      TrashMediaFilesRequest(fnames: filenames).writeToBuffer(),
    );
  }

  @override
  Future<int> tagMissingMediaNotes(
    List<int> noteIds, {
    required String tag,
  }) async {
    if (noteIds.isEmpty) return 0;
    final bytes = await _call(
      _backendTagsServiceId,
      _addNoteTagsMethodId,
      NoteIdsAndTagsRequest(
        noteIds: noteIds.map(Int64.new),
        tags: tag,
      ).writeToBuffer(),
    );
    return OpChangesWithCount.fromBuffer(bytes).count;
  }

  @override
  Future<void> emptyMediaTrash() async {
    await _call(
      _backendMediaServiceId,
      _emptyTrashMethodId,
      Empty().writeToBuffer(),
    );
  }

  @override
  Future<void> restoreMediaTrash() async {
    if (!_collections.coreOwnsCollection) {
      final trash = _collections.storage?.mediaTrash;
      if (trash == null) throw UnsupportedError('Media trash unavailable');
      return trash.restoreTrash();
    }
    await _call(
      _backendMediaServiceId,
      _restoreTrashMethodId,
      Empty().writeToBuffer(),
    );
  }
}

/// Local calendar dates use UTC date components to avoid DST rounding.
GraphsResponse localStatisticsReport(
  Iterable<RevlogEntry> entries, {
  required DateTime now,
  required int days,
  Duration rollover = Duration.zero,
  bool filter = false,
  Map<Int64, ({int type, int queue, int interval})> cards = const {},
}) {
  final active = GraphsResponse_CardCounts_Counts();
  final all = GraphsResponse_CardCounts_Counts();
  for (final card in cards.values) {
    void count(GraphsResponse_CardCounts_Counts counts) {
      switch (card.type) {
        case 0:
          counts.newCards++;
        case 1:
          counts.learn++;
        case 2:
          if (card.interval >= 21) {
            counts.mature++;
          } else {
            counts.young++;
          }
        case 3:
          counts.relearn++;
      }
    }

    count(all);
    if (card.queue == -1) {
      active.suspended++;
    } else if (card.queue < 0) {
      active.buried++;
    } else {
      count(active);
    }
  }
  final summary = GraphsResponse_Today();
  // Anki's day boundary is a local clock time, not midnight UTC. Compare
  // local calendar dates after applying the configured rollover so DST days
  // remain one study day even when they are 23 or 25 hours long.
  DateTime studyDay(DateTime value) {
    final local = value.toLocal();
    final localTime = Duration(
      hours: local.hour,
      minutes: local.minute,
      seconds: local.second,
    );
    final date = localTime < rollover
        ? DateTime(local.year, local.month, local.day - 1)
        : DateTime(local.year, local.month, local.day);
    return date;
  }

  int localDay(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  final counts = <int, GraphsResponse_ReviewCountsAndTimes_Reviews>{};
  final times = <int, GraphsResponse_ReviewCountsAndTimes_Reviews>{};
  for (final entry in entries) {
    if (filter && !cards.containsKey(entry.cardId)) continue;
    final entryDate = DateTime.fromMillisecondsSinceEpoch(
      entry.id.value.toInt(),
    );
    final offset = localDay(studyDay(entryDate)) - localDay(studyDay(now));
    if (offset > 0 || offset <= -days) continue;
    if (entry.buttonChosen < 1 ||
        entry.buttonChosen > 4 ||
        entry.reviewKind == RevlogReviewKind.manual ||
        entry.reviewKind == RevlogReviewKind.rescheduled) {
      continue;
    }
    if (offset == 0) {
      summary.answerCount++;
      if (entry.buttonChosen > 1) summary.correctCount++;
      summary.answerMillis += entry.takenMillis;
    }
    final count = counts.putIfAbsent(
      offset,
      GraphsResponse_ReviewCountsAndTimes_Reviews.new,
    );
    final time = times.putIfAbsent(
      offset,
      GraphsResponse_ReviewCountsAndTimes_Reviews.new,
    );
    switch (entry.reviewKind) {
      case RevlogReviewKind.learning:
        count.learn++;
        time.learn += entry.takenMillis;
      case RevlogReviewKind.relearning:
        count.relearn++;
        time.relearn += entry.takenMillis;
      case RevlogReviewKind.review:
        if (entry.lastInterval >= 21) {
          count.mature++;
          time.mature += entry.takenMillis;
        } else {
          count.young++;
          time.young += entry.takenMillis;
        }
      case RevlogReviewKind.filtered:
        count.filtered++;
        time.filtered += entry.takenMillis;
      case RevlogReviewKind.manual || RevlogReviewKind.rescheduled:
        break;
    }
  }
  return GraphsResponse(
    cardCounts: GraphsResponse_CardCounts(
      excludingInactive: active,
      includingInactive: all,
    ),
    today: summary,
    reviews: GraphsResponse_ReviewCountsAndTimes(count: counts, time: times),
  );
}
