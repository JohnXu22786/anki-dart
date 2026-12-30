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
        GraphsResponse_Added,
        GraphsResponse_FutureDue,
        GraphsResponse_Intervals,
        GraphsResponse_Eases,
        GraphsResponse_Hours,
        GraphsResponse_Hours_Hour,
        GraphsResponse_Buttons,
        GraphsResponse_Buttons_ButtonCounts,
        GraphsResponse_CardCounts_Counts,
        GraphsResponse_CardCounts,
        GraphsResponse_ReviewCountsAndTimes,
        GraphsResponse_ReviewCountsAndTimes_Reviews,
        GraphsResponse_TrueRetentionStats,
        GraphsResponse_TrueRetentionStats_TrueRetention;
import 'package:anki_backend_protocol/anki/tags.pb.dart'
    show NoteIdsAndTagsRequest;
import 'package:fixnum/fixnum.dart';
import 'package:html/parser.dart' show parseFragment;
import 'package:anki_backend_models/anki_backend_models.dart'
    show Note, RevlogEntry, RevlogReviewKind, fieldIsEmpty;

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

/// App-local report metadata captured with the same scheduler snapshot.
/// UTC date components represent a calendar day, not a timestamp for review.
final class StatisticsReportSnapshot {
  StatisticsReportSnapshot(
    this.response, {
    this.learningDayUtc,
    Map<int, int>? allCalendarCounts,
  }) : allCalendarCounts = allCalendarCounts == null
           ? null
           : Map.unmodifiable(allCalendarCounts);
  final GraphsResponse response;
  final DateTime? learningDayUtc;
  final Map<int, int>? allCalendarCounts;
}

/// Optional capability; existing Core providers retain their wire API.
abstract interface class StatisticsReportSnapshotProvider {
  LocalStatisticsRouteAdmission captureLocalStatisticsRoute(
    String? visibleProfileId,
  );
  Future<StatisticsReportSnapshot> loadStatisticsSnapshot({
    String search,
    int days,
    bool allCalendarHistory,
  });
}

/// Bound once at local Statistics route admission, never rebound on refresh.
final class LocalStatisticsRouteAdmission {
  const LocalStatisticsRouteAdmission(this.isCurrent, this.changes);
  final bool Function() isCurrent;
  final Stream<Object> changes;

  void Function(String)? bindSearch(void Function(String)? callback) {
    if (callback == null) return null;
    return (query) {
      if (isCurrent()) callback(query);
    };
  }

  void requireCurrent() {
    if (!isCurrent()) {
      throw UnsupportedError(
        'Statistics collection changed; reopen Statistics.',
      );
    }
  }

  Future<T> read<T>(Future<T> Function() operation) async {
    requireCurrent();
    try {
      final value = await operation();
      requireCurrent();
      return value;
    } catch (_) {
      requireCurrent();
      rethrow;
    }
  }
}

/// Use the scheduler's fixed offset at admission, not a later local clock or
/// the timezone offset at the cutoff. Calendar arithmetic uses UTC dates.
DateTime? localStatisticsLearningDay(int cutoff, int minutesEast) {
  final millis = BigInt.from(cutoff) * BigInt.from(1000);
  if (millis.abs() > BigInt.from(8640000000000000) ||
      minutesEast < -1440 ||
      minutesEast > 1440) {
    return null;
  }
  try {
    final wallCutoff = DateTime.fromMillisecondsSinceEpoch(
      millis.toInt(),
      isUtc: true,
    ).add(Duration(minutes: minutesEast));
    final day = DateTime.utc(
      wallCutoff.year,
      wallCutoff.month,
      wallCutoff.day,
    ).subtract(const Duration(days: 1));
    return day.year >= 1 && day.year <= 9999 ? day : null;
  } on ArgumentError {
    return null;
  }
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

// Resolve ordinary field substitutions without running a card or its scripts.
// Preserve the raw scan too: these extra references must never authorize a move.
final _fieldMedia = RegExp(
  r'''(?:\[(?:sound|video):|\b(?:src|href|poster)\s*=\s*["']?)[^"'\]\r\n<>]*\{\{''',
  caseSensitive: false,
);

String expandMediaFields(String template, Map<String, String> fields) {
  // Conditional sections require a card context. Do not turn inactive
  // branches into missing-file tags. The raw scan still protects their files.
  if (!_fieldMedia.hasMatch(template)) return '';
  final stack = <String>[];
  final unconditional = StringBuffer();
  var cursor = 0;
  final sections = RegExp(r'\{\{\s*([#^/])([^{}]+)\}\}');
  for (final match in sections.allMatches(template)) {
    final field = match[2]!.trim();
    if (stack.isEmpty) {
      unconditional.write(template.substring(cursor, match.start));
    }
    if (match[1] == '/') {
      if (stack.isEmpty || stack.removeLast() != field) return '';
      if (stack.isEmpty) unconditional.write('{{unresolved:section}}');
    } else {
      stack.add(field);
    }
    cursor = match.end;
  }
  if (stack.isNotEmpty) return '';
  unconditional.write(template.substring(cursor));
  template = unconditional.toString();
  if (!_fieldMedia.hasMatch(template)) return '';
  String expand(String raw) =>
      raw.replaceAllMapped(RegExp(r'\{\{([^{}:]+)\}\}'), (match) {
        final value = fields[match[1]!.trim()];
        if (value == null || value.contains(RegExp(r'''[<>"'{}\[\]\r\n]'''))) {
          return match[0]!;
        }
        return value;
      });
  final out = StringBuffer();
  for (final marker in RegExp(
    r'\[(?:sound|video):[^\]]+\]',
  ).allMatches(template)) {
    if (marker[0]!.contains('{{')) out.writeln(expand(marker[0]!));
  }
  if (template.contains('<')) {
    final dom = parseFragment(template);
    for (final node in dom.querySelectorAll('[src],[href],[poster]')) {
      for (final name in ['src', 'href', 'poster']) {
        final raw = node.attributes[name];
        if (raw == null || !raw.contains('{{')) continue;
        final value = expand(raw)
            .replaceAll('&', '&amp;')
            .replaceAll('"', '&quot;');
        out.writeln('<img src="$value">');
      }
    }
  }
  return out.toString();
}

final _mediaSection = RegExp(
  r'\{\{\s*([#^/])\s*([A-Za-z][A-Za-z0-9 _-]*)\s*\}\}',
);
final _mediaField = RegExp(r'\{\{\s*([A-Za-z][A-Za-z0-9 _-]*)\s*\}\}');
final _sectionImage = RegExp(
  r'<img[ \t]+src="([^"<>\r\n]+)"[ \t]*>',
  caseSensitive: false,
);
final _sectionSound = RegExp(r'\[sound:([^\[\]\r\n]+)\]');
final _sectionText = RegExp(r'[^<>{}\[\]]+');
final _mediaSectionMarker = RegExp(r'\{\{\s*[#^/]');
final _mediaBasename = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$');
final _safeConditionalText = RegExp(r'^[A-Za-z0-9 _.-]*$');
const _reservedMediaFields = {
  'frontside',
  'tags',
  'type',
  'deck',
  'subdeck',
  'card',
  'cardid',
  'cardflag',
};

/// Reports complete image/sound atoms inside fully proven active ordinary
/// sections. Never evaluate HTML, helpers, filters or script. Even inactive
/// branches must parse successfully before any new references are returned.
String expandConditionalMediaFields(String format, Map<String, String> fields) {
  if (!_fieldMedia.hasMatch(format) || !_mediaSectionMarker.hasMatch(format)) {
    return '';
  }
  if (format.length > 65536) return '';
  bool ordinary(String name) =>
      !_reservedMediaFields.contains(name.toLowerCase()) &&
      !RegExp(r'^c[0-9]+$', caseSensitive: false).hasMatch(name) &&
      fields.containsKey(name);

  final sections = <({String name, bool active})>[];
  final result = <String>{};
  for (var cursor = 0; cursor < format.length;) {
    final section = _mediaSection.matchAsPrefix(format, cursor);
    if (section != null) {
      final name = section[2]!.trim();
      if (!ordinary(name)) return '';
      final marker = section[1];
      if (marker == '/') {
        if (sections.isEmpty || sections.removeLast().name != name) return '';
      } else {
        if (sections.length >= 32) return '';
        final nonempty = !fieldIsEmpty(fields[name]!);
        sections.add((
          name: name,
          active:
              (sections.isEmpty || sections.last.active) &&
              (marker == '#' ? nonempty : !nonempty),
        ));
      }
      cursor = section.end;
      continue;
    }
    final image = _sectionImage.matchAsPrefix(format, cursor);
    final atom = image ?? _sectionSound.matchAsPrefix(format, cursor);
    if (atom != null) {
      var understood = true;
      var substituted = false;
      final basename = atom[1]!.replaceAllMapped(_mediaField, (match) {
        final name = match[1]!.trim();
        if (!ordinary(name)) {
          understood = false;
          return '';
        }
        substituted = true;
        final value = fields[name]!;
        if (!_mediaBasename.hasMatch(value) || value.contains('..')) {
          understood = false;
        }
        return value;
      });
      // An empty/complex field in a known inactive branch cannot contribute,
      // but the reference grammar (including field identity) stays strict.
      final rendered = sections.isEmpty || sections.last.active;
      final skeleton = atom[1]!.replaceAllMapped(_mediaField, (match) {
        if (!ordinary(match[1]!.trim())) return '{unknown}';
        return 'x';
      });
      if (!_mediaBasename.hasMatch(skeleton) || skeleton.contains('..')) {
        return '';
      }
      // Unsafe emitted values can open a comment or change markup context
      // for later atoms. Withhold the whole format, not just this atom.
      if (rendered &&
          (!understood ||
              !_mediaBasename.hasMatch(basename) ||
              basename.contains('..'))) {
        return '';
      }
      if (rendered && sections.isNotEmpty && substituted) {
        result.add(
          image == null ? '[sound:$basename]' : '<img src="$basename">',
        );
      }
      cursor = atom.end;
      continue;
    }
    final plainField = _mediaField.matchAsPrefix(format, cursor);
    if (plainField != null) {
      final name = plainField[1]!.trim();
      if (!ordinary(name)) return '';
      if ((sections.isEmpty || sections.last.active) &&
          !_safeConditionalText.hasMatch(fields[name]!)) {
        return '';
      }
      cursor = plainField.end;
      continue;
    }
    final plainText = _sectionText.matchAsPrefix(format, cursor);
    if (plainText == null) return '';
    cursor = plainText.end;
  }
  return sections.isEmpty ? result.join('\n') : '';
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

/// SQLite computes today's summary, card counts, review counts and times,
/// added cards, intervals, future due, hourly answers, answer buttons and
/// true retention, SM-2 ease, stability and difficulty from known stored FSRS
/// memory state. Retrievability still requires Core.
final class CollectionStatisticsMediaProvider
    implements StatisticsMediaProvider, StatisticsReportSnapshotProvider {
  const CollectionStatisticsMediaProvider(
    this._collections, {
    this._localOffsetSecondsForNow,
    this.now,
  });

  final CollectionRuntime _collections;
  final int Function(DateTime)? _localOffsetSecondsForNow;
  final DateTime Function()? now;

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
  }) async =>
      (await loadStatisticsSnapshot(search: search, days: days)).response;

  @override
  LocalStatisticsRouteAdmission captureLocalStatisticsRoute(
    String? visibleProfileId,
  ) {
    final storage = _collections.storage;
    final profile = _collections.openProfileId;
    final lifecycle = _collections.pendingCollectionLifecycle;
    final epoch = _collections.sqliteViewEpoch;
    final ready =
        profile != null &&
        profile.value == visibleProfileId &&
        storage != null &&
        _collections.sqliteViewReady &&
        !_collections.sqliteViewTransitionPending;
    return LocalStatisticsRouteAdmission(
      () =>
          ready &&
          !_collections.coreOwnsCollection &&
          _collections.isInitialized &&
          _collections.sqliteViewReady &&
          !_collections.sqliteViewTransitionPending &&
          _collections.openProfileId == profile &&
          identical(_collections.storage, storage) &&
          identical(_collections.pendingCollectionLifecycle, lifecycle) &&
          identical(_collections.sqliteViewEpoch, epoch),
      _collections.sqliteViewChanges,
    );
  }

  @override
  Future<StatisticsReportSnapshot> loadStatisticsSnapshot({
    String search = '',
    int days = 31,
    bool allCalendarHistory = false,
  }) async {
    if (!_collections.coreOwnsCollection) {
      final storage = _collections.storage;
      if (storage == null || !_collections.isInitialized) {
        throw UnsupportedError('No active collection is available.');
      }
      final profile = _collections.openProfileId;
      final lifecycle = _collections.pendingCollectionLifecycle;
      final epoch = _collections.sqliteViewEpoch;
      void requireCurrentOwner() {
        if (profile == null ||
            !_collections.isInitialized ||
            _collections.coreOwnsCollection ||
            !identical(_collections.storage, storage) ||
            _collections.openProfileId != profile ||
            !identical(_collections.pendingCollectionLifecycle, lifecycle) ||
            !identical(_collections.sqliteViewEpoch, epoch) ||
            !_collections.sqliteViewReady ||
            _collections.sqliteViewTransitionPending) {
          throw StateError('Statistics collection was superseded');
        }
      }

      requireCurrentOwner();
      final now = this.now?.call() ?? DateTime.now();
      final timing = storage.timingTodayForNow(now: now);
      final learningDay = localStatisticsLearningDay(
        timing.nextDayAt,
        now.toLocal().timeZoneOffset.inMinutes,
      );
      late final StatisticsReportCardDataWithMemory cards;
      try {
        cards = await storage.statisticsCardsForReportWithMemory(
          search,
          now: now,
        );
      } catch (_) {
        requireCurrentOwner();
        rethrow;
      }
      requireCurrentOwner();
      final allCalendarCounts = allCalendarHistory ? <int, int>{} : null;
      final response = localStatisticsReport(
        storage.revlog.getAllRevlogEntriesInCardOrder(),
        scheduledCards: cards.scheduledCards,
        easeCards: cards.easeCards,
        memoryCards: cards.memoryCards,
        filter: search.trim().isNotEmpty,
        now: now,
        days: days,
        nextDayAt: timing.nextDayAt,
        daysElapsed: timing.daysElapsed,
        localOffsetSeconds: _localOffsetSecondsForNow?.call(now),
        allCalendarCounts: allCalendarCounts,
      );
      requireCurrentOwner();
      return StatisticsReportSnapshot(
        response,
        learningDayUtc: learningDay,
        allCalendarCounts: allCalendarCounts,
      );
    }
    final bytes = await _call(
      _backendStatsServiceId,
      _graphsMethodId,
      GraphsRequest(search: search, days: days).writeToBuffer(),
    );
    return StatisticsReportSnapshot(GraphsResponse.fromBuffer(bytes));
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
      final dynamicTypes = {
        for (final type in types)
          if (type.templates.any(
            (t) => [
              t.config.qFormat,
              t.config.aFormat,
              t.config.qFormatBrowser,
              t.config.aFormatBrowser,
            ].any(_fieldMedia.hasMatch),
          ))
            type.id.value: type,
      };
      final expanded = <Int64, Set<String>>{};
      final candidates = <Int64, Note>{};
      final originalSchema = storage.editorSchema;
      if (dynamicTypes.isNotEmpty) {
        for (final id in fields.keys) {
          final note = await storage.getNote(id);
          if (note == null) throw StateError('Media sources changed');
          final type = dynamicTypes[note.notetypeId];
          if (type == null) continue;
          if (!type.isCloze &&
              !type.isImageOcclusion &&
              type.fields.length == note.fields.length &&
              type.fields.map((field) => field.name).toSet().length ==
                  type.fields.length &&
              type.templates.any(
                (template) => [
                  template.config.qFormat,
                  template.config.aFormat,
                  template.config.qFormatBrowser,
                  template.config.aFormatBrowser,
                ].any(_mediaSectionMarker.hasMatch),
              )) {
            candidates[id] = note;
          }
          final values = {
            for (
              var i = 0;
              i < type.fields.length && i < note.fields.length;
              i++
            )
              type.fields[i].name: note.fields[i],
          };
          for (final t in type.templates) {
            for (final format in [
              t.config.qFormat,
              t.config.aFormat,
              t.config.qFormatBrowser,
              t.config.aFormatBrowser,
            ]) {
              final extra = expandMediaFields(format, values);
              if (extra.isNotEmpty) {
                (expanded[id] ??= <String>{}).add(extra);
              }
            }
          }
        }
      }
      final conditionalDisplay = <String>{};
      final cardsByNote = await storage.cardsOfNotes(candidates.keys);
      for (final entry in cardsByNote.entries) {
        final note = candidates[entry.key]!;
        final type = dynamicTypes[note.notetypeId]!;
        final seen = <int>{};
        final ambiguous = <int>{};
        for (final card in entry.value) {
          if (!seen.add(card.templateIdx)) ambiguous.add(card.templateIdx);
        }
        final values = {
          for (var index = 0; index < type.fields.length; index++)
            type.fields[index].name: note.fields[index],
        };
        for (final ordinal in seen.difference(ambiguous)) {
          final matches = type.templates
              .where((template) => template.ord == ordinal)
              .toList();
          if (matches.length != 1) continue;
          final template = matches.single.config;
          for (final format in [
            template.qFormat,
            template.aFormat,
            template.qFormatBrowser,
            template.aFormatBrowser,
          ]) {
            final extra = expandConditionalMediaFields(format, values);
            if (extra.isNotEmpty) conditionalDisplay.add(extra);
          }
        }
      }
      final missingIds = {
        for (final entry in fields.entries)
          if (localMediaCheckResponse([
            entry.value,
            ...?expanded[entry.key],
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
        fields.values
            .followedBy(expanded.values.expand((values) => values))
            .followedBy(conditionalDisplay),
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
                    if (storage.editorSchema != originalSchema) {
                      throw StateError('Templates changed');
                    }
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

// Mirrors the pinned Core graph. Due is signed i32, while timestamp offset
// calculation is signed i64 and days_elapsed is cast to i32 by Core.
GraphsResponse_FutureDue _localFutureDue(
  Map<Int64, StatisticsScheduledCard> cards,
  int cutoff,
  int daysElapsed,
) {
  final buckets = <int, int>{};
  var haveBacklog = false;
  final float32 = Float32List(1);
  double f32(double value) {
    float32[0] = value;
    return float32[0];
  }

  var dailyLoad = 0.0;
  final daySeconds = BigInt.from(Duration.secondsPerDay);
  final nextDayStart = BigInt.from(cutoff);
  final today = BigInt.from(daysElapsed).toSigned(32);
  // Core iterates the selected cards in ID order, which also makes the
  // rounding of its single-precision accumulation deterministic.
  final ids = cards.keys.toList()..sort();
  for (final id in ids) {
    final card = cards[id]!;
    if (card.type == 0 || card.queue == -1) continue;
    // Core is_filtered uses odid > 0, including a filtered card with odue=0.
    final due = card.originalDeckId > Int64.ZERO ? card.originalDue : card.due;
    final rawDue = BigInt.from(due);
    final relative = due > 1000000000
        ? (rawDue - nextDayStart) ~/ daySeconds
        : rawDue - today;
    final day = relative.toSigned(32).toInt();
    final interval = card.interval < 1 ? 1 : card.interval;
    final reciprocal = f32(1.0 / f32(interval.toDouble()));
    dailyLoad = f32(dailyLoad + reciprocal);
    if (day <= 0 && (card.queue == -2 || card.queue == -3)) continue;
    haveBacklog = haveBacklog || day < 0;
    buckets.update(day, (count) => count + 1, ifAbsent: () => 1);
  }
  // Rust's f32→u32 cast truncates and saturates.
  final load = dailyLoad >= 4294967295 ? 4294967295 : dailyLoad.truncate();
  return GraphsResponse_FutureDue(
    futureDue: buckets,
    haveBacklog: haveBacklog,
    dailyLoad: load,
  );
}

GraphsResponse_Eases? _localEase(
  Map<Int64, ({int type, int queue, int interval})> cards,
  Map<Int64, StatisticsEaseCard>? easeCards,
) {
  if (easeCards == null || easeCards.length != cards.length) return null;
  final values = <int>[];
  final bins = <int, int>{};
  for (final entry in cards.entries) {
    final input = easeCards[entry.key];
    if (input == null) return null;
    if (input.hasMemoryState ||
        (entry.value.type != 2 && entry.value.type != 3)) {
      continue;
    }
    final factor = input.factor;
    if (factor == null || factor < 0 || factor > 0xffff) return null;
    values.add(factor);
    bins.update(factor ~/ 10, (count) => count + 1, ifAbsent: () => 1);
  }
  values.sort();
  final mid = values.length ~/ 2;
  // Raw u16 factors and their half-integer median are exact f32 values;
  // quantize the final division to the same f32 precision as Core.
  final median = values.isEmpty
      ? 0.0
      : values.length.isEven
      ? (values[mid - 1] + values[mid]) / 2
      : values[mid].toDouble();
  final average = Float32List(1)..[0] = median / 10;
  return GraphsResponse_Eases(eases: bins, average: average[0]);
}

({GraphsResponse_Intervals? stability, GraphsResponse_Eases? difficulty})
_localMemoryGraphs(
  Map<Int64, ({int type, int queue, int interval})> cards,
  Map<Int64, StatisticsMemoryCard>? memoryCards,
) {
  const absent = (stability: null, difficulty: null);
  if (memoryCards == null || memoryCards.length != cards.length) return absent;
  final stabilityBins = <int, int>{};
  final difficultyBins = <int, int>{};
  final normalized = <double>[];
  var stabilityKnown = true;
  var difficultyKnown = true;
  double f32(double value) => (Float32List(1)..[0] = value)[0];
  for (final id in cards.keys) {
    final state = memoryCards[id];
    if (state == null || state.kind == StatisticsMemoryKind.unavailable) {
      return absent;
    }
    final s = state.stability;
    final d = state.difficulty;
    if (state.kind == StatisticsMemoryKind.noMemory) {
      if (s != null || d != null) return absent;
      continue;
    }
    if (s == null || d == null) return absent;
    // Core's state already has f32 precision. Rust round() is half away
    // from zero; its f32-to-u32 conversion saturates. Clamp before round()
    // to avoid converting a huge floating-point value into a Dart integer.
    final s32 = f32(s);
    if (!s32.isFinite || s32 < 0) {
      stabilityKnown = false;
    } else {
      final bucket = s32 >= 4294967296.0 ? 0xffffffff : s32.round();
      stabilityBins.update(bucket, (count) => count + 1, ifAbsent: () => 1);
    }
    final d32 = f32(d);
    if (!d32.isFinite || d32 < 1 || d32 > 10) {
      difficultyKnown = false;
    } else {
      final value = f32(f32(d32 - 1) / 9);
      final percent = f32(value * 100);
      final bucket = percent == 100 ? 99 : percent.floor();
      difficultyBins.update(bucket, (count) => count + 1, ifAbsent: () => 1);
      normalized.add(value);
    }
  }
  normalized.sort();
  final mid = normalized.length ~/ 2;
  final median = normalized.isEmpty
      ? 0.0
      : normalized.length.isEven
      ? f32(f32(normalized[mid - 1] + normalized[mid]) / 2)
      : normalized[mid];
  final average = f32(median * 100);
  return (
    stability: stabilityKnown
        ? GraphsResponse_Intervals(intervals: stabilityBins)
        : null,
    difficulty: difficultyKnown
        ? GraphsResponse_Eases(
            eases: difficultyBins,
            // The pinned Core Eases average is a proto3 nonoptional
            // float. Its zero default is omitted on the wire, while the
            // enclosing difficulty graph remains present (including empty).
            average: average == 0 ? null : average,
          )
        : null,
  );
}

/// Local calendar dates use UTC date components to avoid DST rounding.
GraphsResponse localStatisticsReport(
  Iterable<RevlogEntry> entries, {
  required DateTime now,
  required int days,
  Duration rollover = Duration.zero,
  int? nextDayAt,
  bool filter = false,
  Map<Int64, ({int type, int queue, int interval})> cards = const {},
  Map<Int64, StatisticsScheduledCard>? scheduledCards,
  Map<Int64, StatisticsEaseCard>? easeCards,
  Map<Int64, StatisticsMemoryCard>? memoryCards,
  int? daysElapsed,
  int? localOffsetSeconds,
  Map<int, int>? allCalendarCounts,
}) {
  // Only actual selected scheduling data can establish known future due.
  // Legacy/pure callers without it keep that graph absent.
  if (scheduledCards != null) {
    cards = {
      for (final entry in scheduledCards.entries)
        entry.key: (
          type: entry.value.type,
          queue: entry.value.queue,
          interval: entry.value.interval,
        ),
    };
  }
  final active = GraphsResponse_CardCounts_Counts();
  final all = GraphsResponse_CardCounts_Counts();
  final intervals = <int, int>{};
  for (final card in cards.values) {
    // Core's interval histogram includes all selected review/relearn cards,
    // even if suspended or buried, and does not use the revlog date window.
    if (card.type == 2 || card.type == 3) {
      intervals.update(card.interval, (count) => count + 1, ifAbsent: () => 1);
    }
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
  // Core uses fixed 86400-second buckets relative to the scheduler cutoff.
  // Today includes the exact lower boundary, whereas the graph truncates
  // signed seconds toward zero and puts that second in the prior bucket.
  final local = now.toLocal();
  final wall = DateTime.utc(
    local.year,
    local.month,
    local.day,
  ).add(rollover).subtract(local.timeZoneOffset);
  final cutoff =
      nextDayAt ??
      (wall.isAfter(now) ? wall : wall.add(const Duration(days: 1)))
              .millisecondsSinceEpoch ~/
          1000;
  // The added-card graph counts all selected cards, regardless of card state
  // or review date window. Card IDs encode milliseconds since the epoch.
  final added = <int, int>{};
  final secondsPerDay = BigInt.from(Duration.secondsPerDay);
  final millisecondsPerSecond = BigInt.from(1000);
  final rolloverSeconds = BigInt.from(cutoff);
  final minDay = BigInt.from(-2147483648);
  final maxDay = BigInt.from(2147483647);
  for (final id in cards.keys) {
    final seconds = BigInt.parse(id.toString()) ~/ millisecondsPerSecond;
    final offset = seconds - rolloverSeconds;
    // Integer division truncates toward zero, already ceil for negatives.
    // Positive non-integral offsets need one additional bucket.
    var day = offset ~/ secondsPerDay;
    if (offset > BigInt.zero &&
        offset.remainder(secondsPerDay) != BigInt.zero) {
      day += BigInt.one;
    }
    // Mirror the pinned Core floating-point-to-i32 saturating cast.
    if (day < minDay) day = minDay;
    if (day > maxDay) day = maxDay;
    final bucket = day.toInt();
    added.update(bucket, (count) => count + 1, ifAbsent: () => 1);
  }
  final counts = <int, GraphsResponse_ReviewCountsAndTimes_Reviews>{};
  final times = <int, GraphsResponse_ReviewCountsAndTimes_Reviews>{};
  final retentionPeriods =
      <String, GraphsResponse_TrueRetentionStats_TrueRetention>{
        for (final name in [
          'today',
          'yesterday',
          'week',
          'month',
          'year',
          'allTime',
        ])
          name: GraphsResponse_TrueRetentionStats_TrueRetention(),
      };
  final retentionRanges = <(String, int, int)>[
    ('today', cutoff - Duration.secondsPerDay, cutoff),
    (
      'yesterday',
      cutoff - 2 * Duration.secondsPerDay,
      cutoff - Duration.secondsPerDay,
    ),
    ('week', cutoff - 7 * Duration.secondsPerDay, cutoff),
    ('month', cutoff - 30 * Duration.secondsPerDay, cutoff),
    ('year', cutoff - 365 * Duration.secondsPerDay, cutoff),
    ('allTime', 0, cutoff),
  ];
  var hoursAvailable = true;
  final hourPeriods = [
    for (var index = 0; index < 4; index++)
      List.generate(24, (_) => GraphsResponse_Hours_Hour()),
  ];
  final buttonPeriods = [
    for (var index = 0; index < 4; index++)
      GraphsResponse_Buttons_ButtonCounts(
        learning: List.filled(4, 0),
        young: List.filled(4, 0),
        mature: List.filled(4, 0),
      ),
  ];
  final reviewStartMillis =
      BigInt.from(days > 0 ? cutoff - (days + 1) * Duration.secondsPerDay : 0) *
      millisecondsPerSecond;
  final currentOffset = BigInt.from(
    localOffsetSeconds ?? local.timeZoneOffset.inSeconds,
  );
  for (final entry in entries) {
    if (filter && !cards.containsKey(entry.cardId)) continue;
    // Core's graph query applies an inclusive raw millisecond lower bound,
    // but no upper bound. Do not inherit today's summary filters.
    final idMillis = BigInt.parse(entry.id.value.toString());
    if (idMillis >= reviewStartMillis) {
      final stamp = idMillis ~/ millisecondsPerSecond;
      final hour = ((stamp + currentOffset) ~/ BigInt.from(3600))
          .remainder(BigInt.from(24))
          .toInt();
      final kind = entry.reviewKind;
      final button = entry.buttonChosen;
      final hourly =
          kind != RevlogReviewKind.filtered &&
          kind != RevlogReviewKind.manual &&
          kind != RevlogReviewKind.rescheduled;
      // Rust's signed remainder can produce a negative index for a
      // pre-epoch local timestamp. Only Hours becomes unavailable; the
      // independent buttons and existing graphs still use the same history.
      final canCountHour = hourly && hour >= 0 && hour < 24;
      if (hourly && !canCountHour) hoursAvailable = false;
      for (final (index, periodDays) in [(0, 30), (1, 90), (2, 365), (3, 0)]) {
        if (periodDays != 0 &&
            stamp < rolloverSeconds - BigInt.from(periodDays * 86400)) {
          continue;
        }
        if (canCountHour) {
          final bucket = hourPeriods[index][hour];
          bucket.total++;
          if (button > 1) {
            bucket.correct++;
          }
        }
        if (button >= 1 && button <= 4) {
          final counts = buttonPeriods[index];
          final values = switch (kind) {
            RevlogReviewKind.learning ||
            RevlogReviewKind.relearning ||
            RevlogReviewKind.filtered => counts.learning,
            RevlogReviewKind.review =>
              entry.lastInterval < 21 ? counts.young : counts.mature,
            RevlogReviewKind.manual || RevlogReviewKind.rescheduled => null,
          };
          if (values != null) {
            values[button - 1]++;
          }
        }
      }
    }
    // Retention shares Core's raw inclusive revlog bound, not the
    // second-truncated summary bound. Keep the other graphs unchanged.
    final reviewSeconds = idMillis ~/ millisecondsPerSecond;
    final intervalEligible =
        entry.reviewKind == RevlogReviewKind.review ||
        entry.lastInterval <= -Duration.secondsPerDay ||
        entry.lastInterval >= 1;
    if (idMillis >= reviewStartMillis &&
        entry.hasRatingAndAffectsScheduling &&
        intervalEligible) {
      for (final (name, start, end) in retentionRanges) {
        if (reviewSeconds < BigInt.from(start) ||
            reviewSeconds >= BigInt.from(end)) {
          continue;
        }
        final period = retentionPeriods[name]!;
        final young = entry.lastInterval < 21;
        if (entry.buttonChosen == 1) {
          if (young) {
            period.youngFailed++;
          } else {
            period.matureFailed++;
          }
        } else if (young) {
          period.youngPassed++;
        } else {
          period.maturePassed++;
        }
      }
    }
    final seconds = entry.id.value.toInt() ~/ 1000 - cutoff;
    if (seconds >= 0 ||
        entry.buttonChosen < 1 ||
        entry.buttonChosen > 4 ||
        entry.reviewKind == RevlogReviewKind.manual ||
        entry.reviewKind == RevlogReviewKind.rescheduled) {
      continue;
    }
    final offset = seconds ~/ Duration.secondsPerDay;
    // The calendar can retain the same eligible daily buckets for all history
    // without expanding any other graph or the existing finite report range.
    allCalendarCounts?.update(offset, (count) => count + 1, ifAbsent: () => 1);
    if (days > 0 && seconds < -(days + 1) * Duration.secondsPerDay) {
      continue;
    }
    final today = seconds >= -Duration.secondsPerDay;
    if (today) {
      if (entry.lastInterval >= 21) {
        summary.matureCount++;
        if (entry.buttonChosen > 1) summary.matureCorrect++;
      }
      summary.answerCount++;
      if (entry.buttonChosen > 1) summary.correctCount++;
      if (entry.takenMillis != 0) summary.answerMillis += entry.takenMillis;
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
        if (today) summary.learnCount++;
        count.learn++;
        if (entry.takenMillis != 0) time.learn += entry.takenMillis;
      case RevlogReviewKind.relearning:
        if (today) summary.relearnCount++;
        count.relearn++;
        if (entry.takenMillis != 0) time.relearn += entry.takenMillis;
      case RevlogReviewKind.review:
        if (today) summary.reviewCount++;
        if (entry.lastInterval >= 21) {
          count.mature++;
          if (entry.takenMillis != 0) time.mature += entry.takenMillis;
        } else {
          count.young++;
          if (entry.takenMillis != 0) time.young += entry.takenMillis;
        }
      case RevlogReviewKind.filtered:
        if (today) summary.earlyReviewCount++;
        count.filtered++;
        if (entry.takenMillis != 0) time.filtered += entry.takenMillis;
      case RevlogReviewKind.manual || RevlogReviewKind.rescheduled:
        break;
    }
  }
  final memory = _localMemoryGraphs(cards, memoryCards);
  return GraphsResponse(
    cardCounts: GraphsResponse_CardCounts(
      excludingInactive: active,
      includingInactive: all,
    ),
    today: summary,
    hours: hoursAvailable
        ? GraphsResponse_Hours(
            oneMonth: hourPeriods[0],
            threeMonths: hourPeriods[1],
            oneYear: hourPeriods[2],
            allTime: hourPeriods[3],
          )
        : null,
    buttons: GraphsResponse_Buttons(
      oneMonth: buttonPeriods[0],
      threeMonths: buttonPeriods[1],
      oneYear: buttonPeriods[2],
      allTime: buttonPeriods[3],
    ),
    added: GraphsResponse_Added(added: added),
    eases: _localEase(cards, easeCards),
    stability: memory.stability,
    difficulty: memory.difficulty,
    futureDue: scheduledCards != null && daysElapsed != null
        ? _localFutureDue(scheduledCards, cutoff, daysElapsed)
        : null,
    intervals: GraphsResponse_Intervals(intervals: intervals),
    reviews: GraphsResponse_ReviewCountsAndTimes(count: counts, time: times),
    trueRetention: GraphsResponse_TrueRetentionStats(
      today: retentionPeriods['today'],
      yesterday: retentionPeriods['yesterday'],
      week: retentionPeriods['week'],
      month: retentionPeriods['month'],
      year: retentionPeriods['year'],
      allTime: retentionPeriods['allTime'],
    ),
  );
}
