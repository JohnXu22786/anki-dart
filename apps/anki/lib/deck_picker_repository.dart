/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:typed_data';

import 'package:anki_backend_protocol/anki/backend.pb.dart' as backend_proto;
import 'package:anki_backend_protocol/anki/decks.pb.dart';
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    as card_rendering;
import 'package:anki_backend_protocol/anki/import_export.pb.dart'
    as import_proto;
import 'package:anki_backend_protocol/anki/sync.pb.dart' as sync_proto;
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show GraphPreferences, GraphsResponse;
import 'package:anki_backend_protocol/anki/generic.pb.dart' show Empty;
import 'package:anki_backend_protocol/anki/collection.pb.dart'
    as collection_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart'
    show DeckConfig_Config_LeechAction;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart'
    as deck_config_proto;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    show
        SimulateFsrsReviewRequest,
        SimulateFsrsReviewResponse,
        SimulateFsrsWorkloadResponse;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_backend_models/anki_backend_models.dart'
    show
        BrowserCardTemplateRenderer,
        clozeNumbersInFields,
        templateRendersWithFields,
        DeckConfig,
        FsrsLegacyEvaluationMetrics,
        FilteredDeckKind,
        FsrsComputeRetentionProgress,
        FsrsTrainingProgress,
        FsrsTrainingSplitProgress,
        NotetypeId,
        NormalDeckKind,
        checkAndFillFsrsSimulationParameters,
        normalizeDeckName;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_search_parser/anki_search_parser.dart' show deckSearch;
import 'package:anki_dart/anki_dart.dart'
    show
        CustomStudyCramKind,
        FilteredDeckOptions,
        SearchTermState,
        buildCustomStudySearch,
        buildForgottenCardsAvailabilitySearch,
        buildReviewAheadAvailabilitySearch,
        projectTagsDialogInitialization,
        validateCustomStudyInput,
        validateForgottenCardsDays,
        validateReviewAheadDays,
        validatePreviewNewCardsDays;
import 'package:anki_dart/anki_dart.dart' show AnswerAction, QuestionAction;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:anki_dart/deck_picker.dart'
    show DeckPickerExportDeckRequest, DeckPickerExportFormat;
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';

import 'collection_runtime.dart';
import 'database_check_capacity.dart';
import 'database_check_capacity_stub.dart'
    if (dart.library.io) 'database_check_capacity_android.dart';
import 'core_backend_transport.dart';
import 'core_collection_flows.dart';
import 'core_collection_services.dart';
import 'collection_card_browser_controller.dart';
import 'deck_description_editor.dart';
import 'deck_options_editor.dart';
import 'custom_study_review_ahead_request.dart';
import 'custom_study_forgotten_cards_request.dart';
import 'custom_study_preview_new_cards_request.dart';
import 'deck_picker_screen.dart';
import 'reviewer_session_controller.dart';
import 'note_editor_screen.dart';
import 'text_export_delivery.dart';
import 'statistics_media_repository.dart';
import 'import_file.dart';
import 'empty_cards_screen.dart';
import 'sync_auth_store.dart';
import 'sync_endpoint.dart';

typedef _CoreCustomStudyObservation = ({
  String actualPath,
  String identities,
  String flag,
  String fingerprint,
  Int64 selectedId,
  Int64? filteredId,
  String counters,
});

final class _CustomStudyAttempt {
  _CustomStudyAttempt({
    required this.sourceId,
    required this.sourceName,
    required this.command,
    required this.targetName,
    required this.targetId,
  });
  final Int64 sourceId;
  final String sourceName;
  final CustomStudyCommand command;
  final String? targetName;
  final Int64? targetId;
  int? sqlCommitGeneration;
  CustomStudyTransactionReceipt? sqliteReceipt;
  Object? coreOwner;
  Object? coreLifecycle;
  Object? coreAdvisoryEpoch;
  String? coreSourceBefore;
  _CoreCustomStudyObservation? coreBefore;
  _CoreCustomStudyObservation? coreAfter;
  List<Int64> corePreviousMembers = const [];
  bool acknowledged = false;
}

Int64 _customStudyDeckId(DeckPickerDeck deck) =>
    deck.exactId ??
    (throw StateError('exact deck ID required for Custom Study'));

bool _sameEmptyCardsPreview(
  card_rendering.EmptyCardsReport preview,
  card_rendering.EmptyCardsReport current,
) {
  if (preview.report != current.report ||
      preview.notes.length != current.notes.length) {
    return false;
  }
  for (var index = 0; index < preview.notes.length; index++) {
    final oldNote = preview.notes[index];
    final newNote = current.notes[index];
    if (oldNote.noteId != newNote.noteId ||
        oldNote.willDeleteNote != newNote.willDeleteNote ||
        oldNote.cardIds.length != newNote.cardIds.length) {
      return false;
    }
    for (var cardIndex = 0; cardIndex < oldNote.cardIds.length; cardIndex++) {
      if (oldNote.cardIds[cardIndex] != newNote.cardIds[cardIndex]) {
        return false;
      }
    }
  }
  return true;
}

Future<List<int>> _readLocalCsvFile(ImportFile file) async {
  if ((file.size ?? 0) > maxLocalCsvBytes) {
    throw const FormatException('CSV files are limited to 64 MiB.');
  }
  final bytes = <int>[];
  await for (final chunk in file.openRead()) {
    if (bytes.length + chunk.length > maxLocalCsvBytes) {
      throw const FormatException('CSV files are limited to 64 MiB.');
    }
    bytes.addAll(chunk);
  }
  return bytes;
}

void _validateLocalCsvMetadata(import_proto.CsvMetadata metadata, int columns) {
  if (!metadata.hasGlobalNotetype() ||
      metadata.globalNotetype.id <= 0 ||
      !metadata.hasDeckId() ||
      metadata.deckId <= 0) {
    throw ArgumentError('Choose a valid note type and destination deck.');
  }
  final mapping = metadata.globalNotetype.fieldColumns;
  if (mapping.isEmpty ||
      mapping.every((column) => column == 0) ||
      mapping.any((column) => column < 0 || column > columns)) {
    throw ArgumentError('Map at least one CSV column to a note field.');
  }
  for (final column in [metadata.tagsColumn, metadata.guidColumn]) {
    if (column < 0 || column > columns) {
      throw ArgumentError('CSV metadata references a missing column.');
    }
  }
}

Int64 _fsrsIgnoreRevlogsBefore(String value) {
  if (value.isEmpty) return Int64.ZERO;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) throw FormatException('Error parsing date: $value');
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final utcMidnight = DateTime.utc(year, month, day);
  if (utcMidnight.year != year ||
      utcMidnight.month != month ||
      utcMidnight.day != day) {
    throw FormatException('Error parsing date: $value');
  }
  return Int64(utcMidnight.millisecondsSinceEpoch);
}

/// Collection-backed Deck Picker projection shared by all Flutter targets.
/// Unsupported feature routes fail visibly until their backend units are
/// implemented; successful-looking placeholder actions are not emitted.
final class CollectionDeckPickerRepository
    implements
        DeckPickerRepository,
        DeckPickerCompactToolbarOwnerProvider,
        DeckPickerCapturedCollapseProvider,
        DeckPickerNewNotePortProvider,
        DeckPickerExactBrowseDeckProvider,
        DeckPickerExactStudyProvider,
        DeckPickerExportDeckProvider,
        DeckPickerImportProvider,
        DeckPickerImportTargetProvider,
        DeckPickerCommittedImportRecoveryProvider,
        DeckPickerPackageImportProvider,
        DeckPickerCollectionPackageImportProvider,
        DeckPickerCsvImportProvider,
        DeckPickerLocalCsvImportProvider,
        DeckPickerSyncAccountProvider,
        SelfHostedSyncProvider,
        DeckPickerMediaSyncProvider,
        DeckPickerPersistedAuthProvider,
        DeckPickerRenameProvider,
        DeckPickerCreateSubdeckProvider,
        DeckPickerDeleteProvider,
        DeckPickerConfirmedDeleteProvider,
        DeckPickerRebuildFilteredDeckProvider,
        DeckPickerUnburyProvider,
        FilteredDeckEditorProvider,
        DeckPickerEmptyFilteredDeckProvider,
        DeckPickerDescriptionProvider,
        DeckPickerCollectionDayProvider,
        DeckPickerCustomStudyProvider,
        DeckPickerCustomStudyTargetProvider,
        DeckPickerCustomStudyTagDefaultsProvider,
        DeckPickerReviewAheadProvider,
        DeckPickerForgottenCardsProvider,
        DeckPickerPreviewNewCardsProvider,
        DeckPickerOptionsProvider,
        DeckPickerPresetAssociationProvider,
        DeckPickerIgnoredBeforeCountProvider,
        DeckPickerFsrsSimulationProvider,
        DeckPickerFsrsOptimalRetentionProvider,
        DeckPickerCurrentPresetFsrsParametersProvider,
        DeckPickerFsrsLegacyEvaluationProvider,
        DeckPickerFsrsHealthCheckProvider,
        DeckPickerFsrsOptimizationProvider,
        DeckPickerExtendLimitsProvider,
        DeckPickerCollectionUndoProvider,
        DeckPickerUndoHistoryStatusProvider,
        DeckPickerDatabaseCheckProvider,
        DeckPickerDatabaseCheckTargetProvider,
        DeckPickerDatabaseCheckCapacityTargetProvider,
        StatisticsMediaProvider,
        StatisticsReportSnapshotProvider,
        EmptyCardsReceiptProvider {
  @override
  bool Function()? captureCompactToolbarOwner(String? visibleProfileId) {
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final core = collections.coreOwnsCollection;
    final storage = collections.storage;
    final backend = collections.coreBackend;
    final epoch = core
        ? collections.coreAdvisoryEpoch
        : collections.sqliteViewEpoch;
    bool current() =>
        visibleProfileId != null &&
        visibleProfileId.isNotEmpty &&
        profile != null &&
        profile.value == visibleProfileId &&
        collections.isInitialized &&
        collections.openProfileId == profile &&
        collections.isOpenFor(profile) &&
        collections.coreOwnsCollection == core &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        (core
            ? backend != null &&
                  identical(collections.coreBackend, backend) &&
                  collections.coreAdvisoryReady &&
                  identical(collections.coreAdvisoryEpoch, epoch)
            : storage != null &&
                  identical(collections.storage, storage) &&
                  collections.sqliteViewReady &&
                  !collections.sqliteViewTransitionPending &&
                  identical(collections.sqliteViewEpoch, epoch));
    return current() ? current : null;
  }

  // Keep uncertain attempts scoped to the original profile, including a
  // close/reopen of that profile. An old callback cannot clear a newer attempt.
  static final _runtimeCustomStudyAttempts =
      Expando<Map<ProfileId, _CustomStudyAttempt>>(
        'Custom Study runtime receipts',
      );
  Map<ProfileId, _CustomStudyAttempt> get _unconfirmedCustomStudy =>
      _runtimeCustomStudyAttempts[collections] ??=
          <ProfileId, _CustomStudyAttempt>{};

  @override
  CapturedCustomStudyTarget? captureCustomStudyTarget(
    DeckPickerDeck deck, {
    required String? visibleProfileId,
  }) {
    final id = deck.exactId;
    final profile = collections.openProfileId;
    final collectionCurrent = captureCompactToolbarOwner(visibleProfileId);
    final storageOwner = collections.storage;
    final backendOwner = collections.coreBackend;
    final coreOwned = collections.coreOwnsCollection;
    if (id == null ||
        id <= Int64.ZERO ||
        deck.filtered ||
        profile == null ||
        collectionCurrent == null ||
        (coreOwned ? backendOwner == null : storageOwner == null)) {
      return null;
    }
    final name = normalizeDeckName(deck.name);
    void requireCurrent(bool Function() routeCurrent) {
      if (!collectionCurrent() || !routeCurrent()) {
        throw StateError('Custom Study collection or route changed');
      }
    }

    void requireOwner() {
      if (!collectionCurrent()) {
        throw StateError('Custom Study original collection changed');
      }
    }

    Future<T> lease<T>(
      bool Function() routeCurrent,
      Future<T> Function(CoreCollectionServices?, CollectionSqliteStorage?)
      operation,
    ) async {
      requireCurrent(routeCurrent);
      if (coreOwned) {
        return collections.withCoreCollection((backend, _) async {
          requireCurrent(routeCurrent);
          if (!identical(backend, backendOwner)) {
            throw StateError('Custom Study Core owner changed');
          }
          final result = await operation(_coreServices(backend), null);
          requireCurrent(routeCurrent);
          return result;
        }, exclusive: true);
      }
      return collections.withCapturedSqliteCollection(profile, storageOwner!, (
        owner,
      ) async {
        requireCurrent(routeCurrent);
        if (!identical(owner, storageOwner)) {
          throw StateError('Custom Study SQLite owner changed');
        }
        final result = await operation(null, owner);
        requireCurrent(routeCurrent);
        return result;
      });
    }

    Future<String> sourceFingerprint(
      CoreCollectionServices? core,
      CollectionSqliteStorage? owner,
      void Function() require,
    ) async {
      require();
      if (core != null) {
        final actual = await core.getDeck(id);
        require();
        if (actual.id != id ||
            !actual.hasNormal() ||
            normalizeDeckName(actual.name) != name) {
          throw StateError('Custom Study exact normal deck changed');
        }
        return base64Encode(actual.writeToBuffer());
      }
      final actual = owner!.decks.getDeck(id);
      if (actual == null ||
          actual.kind is! NormalDeckKind ||
          normalizeDeckName(actual.name) != name) {
        throw StateError('Custom Study exact normal deck changed');
      }
      return base64Encode(actual.toProto().writeToBuffer());
    }

    List<Int64> exactIds(Iterable<Int64> input, {Int64? mustContain}) {
      final ids = input.toList()..sort((a, b) => a.compareTo(b));
      if (ids.any((value) => value <= Int64.ZERO) ||
          ids.toSet().length != ids.length ||
          (mustContain != null && !ids.contains(mustContain))) {
        throw StateError('Invalid exact deck/card identities');
      }
      return ids;
    }

    Future<bool> hasCards(bool Function() routeCurrent) =>
        lease(routeCurrent, (core, owner) async {
          void require() => requireCurrent(routeCurrent);
          await sourceFingerprint(core, owner, require);
          require();
          final List<Int64> descendants;
          if (core != null) {
            final result = await core.getDeckAndChildNames(id);
            require();
            descendants = exactIds(
              result.entries.map((entry) => entry.id),
              mustContain: id,
            );
          } else {
            final source = owner!.decks.getDeck(id)!;
            descendants = exactIds(
              owner.decks.deckIdWithChildren(source),
              mustContain: id,
            );
          }
          // The upstream Decks.cardCount includes cards whose home deck
          // (odid) matches as well as their current deck (did), even when
          // the card is borrowed into an unrelated filtered deck.
          final query = 'did:${descendants.join(',')}';
          final found = core != null
              ? (await core.searchCards(query)).ids.isNotEmpty
              : await owner!.hasCardsMatchingSearch(query);
          require();
          return found;
        });

    Future<Int64?> coreTargetByName(
      CoreCollectionServices core,
      String target,
      void Function() require,
    ) async {
      try {
        final result = await core.getDeckIdByName(target);
        require();
        if (result.did <= Int64.ZERO) {
          throw StateError('Invalid Core target ID');
        }
        return result.did;
      } on CoreBackendException catch (error) {
        require();
        // Treat only the pinned typed not-found answer as absence, never a
        // transport error or a loosely matched error message.
        if (backend_proto.BackendError.fromBuffer(error.bytes).kind ==
            backend_proto.BackendError_Kind.NOT_FOUND_ERROR) {
          return null;
        }
        rethrow;
      }
    }

    Future<List<List<Object?>>> coreRawQuery(
      String sql,
      List<Object?> args,
      void Function() require,
    ) async {
      // Called only inside this capability's exclusive Core lease; never via
      // another runtime call or an independently resolved current backend.
      require();
      final bytes = await backendOwner!.runDbCommand(
        Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'kind': 'query',
              'first_row_only': false,
              'sql': sql,
              'args': args,
            }),
          ),
        ),
      );
      require();
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! List || decoded.any((row) => row is! List)) {
        throw StateError('Core raw Custom Study readback unavailable');
      }
      return decoded.map((row) => List<Object?>.from(row as List)).toList();
    }

    Future<({List<Object?> canonical, List<Int64> ids})> coreRawRows(
      String table,
      String selector,
      Int64 value,
      void Function() require,
    ) async {
      final columns = switch ((table, selector)) {
        ('decks', 'id') => const [
          'id',
          'name',
          'mtime_secs',
          'usn',
          'common',
          'kind',
        ],
        ('cards', 'did') || ('cards', 'id') => const [
          'id',
          'nid',
          'did',
          'ord',
          'mod',
          'usn',
          'type',
          'queue',
          'due',
          'ivl',
          'factor',
          'reps',
          'lapses',
          'left',
          'odue',
          'odid',
          'flags',
          'data',
        ],
        _ => throw StateError('Unsupported Core raw Custom Study scope'),
      };
      String storageClass(String column) => switch ((table, column)) {
        ('decks', 'name') || ('cards', 'data') => 'text',
        ('decks', 'common') || ('decks', 'kind') => 'blob',
        _ => 'integer',
      };
      final info = await coreRawQuery(
        "SELECT name,type,\"notnull\",pk FROM pragma_table_info('$table') ORDER BY cid",
        const [],
        require,
      );
      if (info.length != columns.length ||
          List.generate(columns.length, (i) {
            final column = columns[i];
            final row = info[i];
            final notNull = table == 'cards' && column == 'id' ? 0 : 1;
            return row.length == 4 &&
                row[0] == column &&
                row[1] is String &&
                (row[1] as String).toLowerCase() == storageClass(column) &&
                row[2] == notNull &&
                row[3] == (column == 'id' ? 1 : 0);
          }).contains(false)) {
        throw StateError('Core raw Custom Study schema is unsupported');
      }
      // INTEGER values cross the JSON proxy as canonical decimal strings.
      // SQL HEX preserves the actual TEXT/BLOB bytes, including unknown fields.
      final projections = <String>[
        for (final column in columns) ...[
          'typeof("$column")',
          "CASE WHEN typeof(\"$column\") IN ('text','blob') "
              'THEN hex(CAST("$column" AS BLOB)) '
              "WHEN typeof(\"$column\") = 'integer' THEN CAST(\"$column\" AS TEXT) "
              'ELSE NULL END',
        ],
      ];
      final rows = await coreRawQuery(
        'SELECT ${projections.join(', ')} FROM $table '
        'WHERE $selector = CAST(? AS INTEGER) ORDER BY id',
        [value.toString()],
        require,
      );
      final ids = <Int64>[];
      for (final row in rows) {
        if (row.length != columns.length * 2) {
          throw StateError('Invalid Core raw row');
        }
        for (var i = 0; i < columns.length; i++) {
          final type = row[i * 2];
          final raw = row[i * 2 + 1];
          if (type != storageClass(columns[i])) {
            throw StateError(
              'Core raw Custom Study storage class does not match schema',
            );
          }
          if (type == 'integer') {
            if (raw is! String || Int64.tryParseInt(raw)?.toString() != raw) {
              throw StateError('Invalid Core raw integer');
            }
          } else if (type == 'text' || type == 'blob') {
            if (raw is! String ||
                raw.length.isOdd ||
                !RegExp(r'^[0-9A-F]*$').hasMatch(raw)) {
              throw StateError('Invalid Core raw bytes');
            }
          } else {
            throw StateError('Unsupported Core raw storage class');
          }
        }
        if (row[0] != 'integer') throw StateError('Invalid Core raw identity');
        final rowId = Int64.parseInt(row[1] as String);
        final selectorIndex = columns.indexOf(selector) * 2;
        if (row[selectorIndex] != 'integer' ||
            row[selectorIndex + 1] != value.toString()) {
          throw StateError('Invalid Core raw row membership');
        }
        ids.add(rowId);
      }
      final sorted = exactIds(ids);
      if (jsonEncode(sorted.map((id) => id.toString()).toList()) !=
          jsonEncode(ids.map((id) => id.toString()).toList())) {
        throw StateError('Unordered Core raw row identities');
      }
      return (canonical: [info, columns, rows], ids: ids);
    }

    Future<({String name, String fingerprint, int members, List<Int64> memberIds})>
    coreFilteredFingerprint(
      CoreCollectionServices core,
      Int64 targetId,
      void Function() require, {
      bool requireRaw = true,
    }) async {
      final target = await core.getDeck(targetId);
      require();
      if (target.id != targetId || !target.hasFiltered()) {
        throw StateError('Custom Study target is not a filtered deck');
      }
      final found = await core.searchCards('did:$targetId');
      require();
      final members = <Int64>[];
      for (final cardId in exactIds(found.ids)) {
        final card = await core.getCard(cardId);
        require();
        if (card.id != cardId) {
          throw StateError('Custom Study target card changed');
        }
        if (card.deckId == targetId) members.add(cardId);
      }
      String fingerprint = '';
      if (requireRaw) {
        try {
          final rawDeck = await coreRawRows('decks', 'id', targetId, require);
          final rawCards = await coreRawRows('cards', 'did', targetId, require);
          if (rawDeck.ids.length != 1 ||
              rawDeck.ids.single != targetId ||
              jsonEncode(rawCards.ids.map((id) => id.toString()).toList()) !=
                  jsonEncode(members.map((id) => id.toString()).toList())) {
            throw StateError(
              'Core raw Custom Study rows do not match actual identities',
            );
          }
          fingerprint = sha256
              .convert(
                utf8.encode(
                  jsonEncode([rawDeck.canonical, rawCards.canonical]),
                ),
              )
              .toString();
        } on Object catch (error) {
          require();
          throw StateError(
            'Existing Core Custom Study replacement cannot be safely verified: $error',
          );
        }
      }
      return (
        name: normalizeDeckName(target.name),
        fingerprint: fingerprint,
        members: members.length,
        memberIds: List<Int64>.unmodifiable(members),
      );
    }

    Future<String> corePhysicalPath(void Function() require) async {
      final rows = await coreRawQuery(
        "SELECT name,file FROM pragma_database_list WHERE name='main'",
        const [],
        require,
      );
      if (rows.length != 1 ||
          rows.single.length != 2 ||
          rows.single[0] != 'main' ||
          rows.single[1] is! String ||
          (rows.single[1] as String).isEmpty ||
          rows.single[1] == ':memory:') {
        throw StateError('Core actual collection path is unavailable');
      }
      return rows.single[1] as String;
    }

    Future<String> coreLimitFlag(void Function() require) async {
      // A fixed exact config read. Preserve absence and actual raw value;
      // do not infer parent-limit arithmetic from this flag or client locale.
      final rows = await coreRawQuery(
        'SELECT typeof("KEY"),hex(CAST("KEY" AS BLOB)),typeof(val),hex(val), '
        'typeof(usn),CAST(usn AS TEXT),typeof(mtime_secs),CAST(mtime_secs AS TEXT) FROM config WHERE "KEY" = ?',
        const ['applyAllParentLimits'],
        require,
      );
      if (rows.isEmpty) return 'absent';
      if (rows.length != 1 ||
          rows.single.length != 8 ||
          rows.single[0] != 'text' ||
          rows.single[1] != '6170706C79416C6C506172656E744C696D697473' ||
          rows.single[2] != 'blob' ||
          rows.single[3] is! String || rows.single[4] != 'integer' ||
          rows.single[5] is! String || Int64.tryParseInt(rows.single[5] as String)?.toString() != rows.single[5] ||
          rows.single[6] != 'integer' || rows.single[7] is! String || Int64.tryParseInt(rows.single[7] as String)?.toString() != rows.single[7]) {
        throw StateError('Core parent-limit flag could not be read exactly');
      }
      final hex = rows.single[3] as String;
      if (hex.length.isOdd || !RegExp(r'^[0-9A-F]*$').hasMatch(hex)) throw StateError('Invalid Core flag bytes');
      final bytes = [for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i+2), radix: 16)];
      if (jsonDecode(utf8.decode(bytes)) is! bool) throw StateError('Core parent-limit flag is not a boolean');
      return jsonEncode(rows.single);
    }

    Future<_CoreCustomStudyObservation> coreLimitObservation(
      CoreCollectionServices core,
      Int64 sourceId,
      String sourceName,
      void Function() require,
    ) async {
      final path = await corePhysicalPath(require);
      final flag = await coreLimitFlag(require);
      final names = sourceName.split('::');
      final ids = <Int64>[sourceId];
      final expectedNames = <String>[sourceName];
      for (var i = 1; i < names.length; i++) {
        final parentName = names.take(i).join('::');
        final parentId = await coreTargetByName(core, parentName, require);
        if (parentId == null) {
          throw StateError('Core Custom Study ancestor unavailable');
        }
        ids.add(parentId);
        expectedNames.add(parentName);
      }
      exactIds(ids);
      final rows = <Object?>[];
      final counters = <String>[];
      for (var i = 0; i < ids.length; i++) {
        final actual = await core.getDeck(ids[i]);
        require();
        if (actual.id != ids[i] ||
            !actual.hasNormal() ||
            normalizeDeckName(actual.name) != expectedNames[i]) {
          throw StateError('Core Custom Study exact ancestor changed');
        }
        final raw = await coreRawRows('decks', 'id', ids[i], require);
        if (raw.ids.length != 1 || raw.ids.single != ids[i]) {
          throw StateError('Core raw ancestor row missing');
        }
        rows.add(raw.canonical);
        final common = actual.common;
        counters.add(
          '${actual.id}: day ${common.lastDayStudied}, new ${common.newStudied}, review ${common.reviewStudied}, extendNew ${actual.normal.extendNew}, extendReview ${actual.normal.extendReview}',
        );
      }
      final current = await core.getCurrentDeck();
      require();
      if (current.id <= Int64.ZERO) {
        throw StateError('Core current deck unavailable');
      }
      return (
        actualPath: path,
        identities: jsonEncode([
          for (var i = 0; i < ids.length; i++)
            [ids[i].toString(), expectedNames[i]],
        ]),
        flag: flag,
        fingerprint: sha256.convert(utf8.encode(jsonEncode(rows))).toString(),
        selectedId: current.id,
        filteredId: null,
        counters: counters.join('; '),
      );
    }

    Future<_CoreCustomStudyObservation> coreFilteredObservation(
      CoreCollectionServices core,
      Int64 sourceId,
      String sourceName,
      Int64 targetId,
      String targetName,
      void Function() require,
      {List<Int64> previousMembers = const []}
    ) async {
      final path = await corePhysicalPath(require);
      final source = await core.getDeck(sourceId);
      require();
      if (source.id != sourceId ||
          !source.hasNormal() ||
          normalizeDeckName(source.name) != sourceName) {
        throw StateError('Core exact source changed');
      }
      final rawSource = await coreRawRows('decks', 'id', sourceId, require);
      if (rawSource.ids.length != 1 || rawSource.ids.single != sourceId) {
        throw StateError('Core raw source row missing');
      }
      final target = await coreFilteredFingerprint(core, targetId, require);
      final priorRows = <Object?>[];
      for (final priorId in exactIds(previousMembers)) {
        final raw = await coreRawRows('cards', 'id', priorId, require);
        if (raw.ids.length != 1 || raw.ids.single != priorId) throw StateError('Core former filtered member row missing');
        priorRows.add(raw.canonical);
      }
      final selected = await core.getCurrentDeck();
      require();
      if (selected.id != targetId ||
          !selected.hasFiltered() ||
          target.name != targetName ||
          target.members <= 0) {
        throw StateError('Core filtered actual receipt no longer matches');
      }
      return (
        actualPath: path,
        identities: jsonEncode([
          sourceId.toString(),
          sourceName,
          targetId.toString(),
          targetName,
        ]),
        flag: '',
        fingerprint: sha256
            .convert(
              utf8.encode(
                jsonEncode([rawSource.canonical, target.fingerprint, priorRows]),
              ),
            )
            .toString(),
        selectedId: selected.id,
        filteredId: targetId,
        counters: '${target.members} actual filtered members',
      );
    }

    Future<PreparedCustomStudy> prepare(
      CustomStudyCommand command,
      bool Function() routeCurrent,
    ) async {
      _validateCustomStudyCommand(command);
      // Snapshot the request itself so mutable tag lists cannot be changed
      // between confirmation and dispatch.
      final tags = command.tags;
      final frozen = tags == null
          ? command
          : CustomStudyCommand.tags(
              CustomStudyTagsRequest(
                state: tags.state,
                cardLimit: tags.cardLimit,
                includedTags: List.unmodifiable(tags.includedTags),
                excludedTags: List.unmodifiable(tags.excludedTags),
              ),
            );
      final prepared = await lease(routeCurrent, (core, owner) async {
        void require() => requireCurrent(routeCurrent);
        if (_unconfirmedCustomStudy.containsKey(profile)) {
          throw StateError(
            'Earlier Custom Study result is unconfirmed; review it first',
          );
        }
        final source = await sourceFingerprint(core, owner, require);
        require();
        String? targetName;
        Int64? targetId;
        String? fingerprint;
        String? replacementName;
        List<Int64> previousMembers = const [];
        if (frozen.createsFiltered) {
          if (core != null) {
            targetName = await core.verifiedCustomStudySessionName();
            require();
            if (targetName == null) {
              throw StateError(
                'Custom Study session name could not be verified from Core',
              );
            }
            targetId = await coreTargetByName(core, targetName, require);
            require();
            if (targetId != null) {
              final target = await coreFilteredFingerprint(
                core,
                targetId,
                require,
              );
              require();
              replacementName = target.name;
              fingerprint = target.fingerprint;
              previousMembers = target.memberIds;
            }
          } else {
            final actualOwner = owner!;
            targetName = frozen.mode == CustomStudyMode.tags
                ? 'Custom Study Session ${DateTime.now().millisecondsSinceEpoch}'
                : 'Custom Study Session';
            targetId = actualOwner.decks.getDeckId(targetName);
            if (targetId != null) {
              final target = actualOwner.decks.getDeck(targetId);
              if (target == null ||
                  target.kind is! FilteredDeckKind ||
                  frozen.mode == CustomStudyMode.tags) {
                throw StateError('Custom Study target name already exists');
              }
              replacementName = target.name;
              fingerprint = actualOwner.customStudyFilteredTargetFingerprint(
                targetId,
              );
            }
          }
        }
        return (
          source: source,
          targetName: targetName,
          targetId: targetId,
          fingerprint: fingerprint,
          replacementName: replacementName,
          previousMembers: previousMembers,
        );
      });
      requireCurrent(routeCurrent);
      var used = false;
      return PreparedCustomStudy(
        replacementName: prepared.replacementName,
        execute: ({required replacementConfirmed, required routeCurrent}) async {
          if (used) {
            throw StateError('Custom Study confirmation was already used');
          }
          used = true;
          if (prepared.replacementName != null && !replacementConfirmed) {
            throw StateError('Custom Study replacement was not confirmed');
          }
          return lease(routeCurrent, (core, owner) async {
            void require() => requireCurrent(routeCurrent);
            if (_unconfirmedCustomStudy.containsKey(profile)) {
              throw StateError(
                'Earlier Custom Study result is unconfirmed; review it first',
              );
            }
            Future<void> verifyBeforeWrite() async {
              final source = await sourceFingerprint(core, owner, require);
              require();
              if (source != prepared.source) {
                throw StateError('Custom Study source changed');
              }
              if (!frozen.createsFiltered) return;
              final targetName = prepared.targetName!;
              if (core != null) {
                final verifiedName = await core
                    .verifiedCustomStudySessionName();
                require();
                if (verifiedName != targetName) {
                  throw StateError('Core Custom Study target name changed');
                }
                final targetId = await coreTargetByName(
                  core,
                  targetName,
                  require,
                );
                require();
                if (targetId != prepared.targetId) {
                  throw StateError('Custom Study target changed');
                }
                if (targetId != null) {
                  final current = await coreFilteredFingerprint(
                    core,
                    targetId,
                    require,
                  );
                  require();
                  if (current.name != prepared.replacementName ||
                      current.fingerprint != prepared.fingerprint) {
                    throw StateError('Custom Study confirmed target changed');
                  }
                }
              } else {
                final actualOwner = owner!;
                final targetId = actualOwner.decks.getDeckId(targetName);
                if (targetId != prepared.targetId) {
                  throw StateError('Custom Study target changed');
                }
                if (targetId != null) {
                  final target = actualOwner.decks.getDeck(targetId);
                  if (target == null ||
                      target.kind is! FilteredDeckKind ||
                      target.name != prepared.replacementName ||
                      actualOwner.customStudyFilteredTargetFingerprint(
                            targetId,
                          ) !=
                          prepared.fingerprint) {
                    throw StateError('Custom Study confirmed target changed');
                  }
                }
              }
            }

            // This first read is under the captured lease. SQLite repeats it
            // again inside its actual undo transaction after the write queue.
            await verifyBeforeWrite();
            require();
            if (!frozen.createsFiltered && frozen.value == 0) {
              return const CustomStudyExecution(changed: false);
            }
            final attempt = _CustomStudyAttempt(
              sourceId: id,
              sourceName: name,
              command: frozen,
              targetName: prepared.targetName,
              targetId: prepared.targetId,
            );
            // Verify actual ancestor rows and the real config flag under the
            // same exclusive lease before dispatch. A missing pinned source
            // formula does not justify disabling valid nested Core behavior.
            String? originalFilteredPath;
            if (core != null) {
              attempt.coreOwner = backendOwner;
              attempt.coreLifecycle = collections.pendingCollectionLifecycle;
              attempt.coreAdvisoryEpoch = collections.coreAdvisoryEpoch;
              attempt.coreSourceBefore = prepared.source;
              if (!frozen.createsFiltered) {
                attempt.coreBefore = await coreLimitObservation(
                  core,
                  id,
                  name,
                  require,
                );
              } else if (prepared.targetId != null) {
                originalFilteredPath = await corePhysicalPath(require);
                attempt.corePreviousMembers = prepared.previousMembers;
              }
              require();
            }
            // Record before dispatch, not only onCommitted: failure during
            // postcommit changeset/receipt/transport processing is uncertain.
            _unconfirmedCustomStudy[profile] = attempt;
            final Int64? resultId;
            final Int64 selectedId;
            if (core != null) {
              await core.customStudy(_coreCustomStudyRequest(id, frozen));
              attempt.acknowledged = true;
              // The write has already been acknowledged. Read-only evidence
              // can still be collected if just the initiating route left,
              // but NEVER if the original collection owner changed.
              requireOwner();
              if (frozen.createsFiltered) {
                final current = await core.getCurrentDeck();
                requireOwner();
                if (!current.hasFiltered() ||
                    normalizeDeckName(current.name) != prepared.targetName ||
                    (prepared.targetId != null &&
                        current.id != prepared.targetId)) {
                  throw StateError(
                    'Custom Study filtered result could not be confirmed',
                  );
                }
                final receipt = await coreFilteredFingerprint(
                  core,
                  current.id,
                  requireOwner,
                  requireRaw: prepared.targetId != null,
                );
                requireOwner();
                if (receipt.members == 0) {
                  throw StateError(
                    'Custom Study filtered result contains no cards',
                  );
                }
                // New filtered creation is an acknowledged actual RPC with
                // actual exact selected result. Optional raw recovery evidence
                // must not erase a valid direct new-session workflow.
                try {
                  final observed = await coreFilteredObservation(
                    core,
                    id,
                    name,
                    current.id,
                    prepared.targetName!,
                    requireOwner,
                    previousMembers: attempt.corePreviousMembers,
                  );
                  if (originalFilteredPath != null &&
                      observed.actualPath != originalFilteredPath) {
                    throw StateError('Core actual opened file changed');
                  }
                  attempt.coreAfter = observed;
                } on Object {
                  requireOwner();
                  if (prepared.targetId != null) rethrow;
                }
                resultId = current.id;
                selectedId = current.id;
              } else {
                final before = attempt.coreBefore!;
                final observed = await coreLimitObservation(
                  core,
                  id,
                  name,
                  requireOwner,
                );
                requireOwner();
                if (observed.actualPath != before.actualPath ||
                    observed.identities != before.identities ||
                    observed.flag != before.flag) {
                  throw StateError(
                    'Core Custom Study actual ancestor or flag receipt changed',
                  );
                }
                // The pinned typed request is authoritative. The exact observed
                // source/parent rows and real flags preserve the actual result;
                // do not guess a parent/day arithmetic formula or reject an
                // acknowledged legal upstream limit based on guessed deltas.
                attempt.coreAfter = observed;
                selectedId = observed.selectedId;
                resultId = null;
              }
            } else {
              final actualOwner = owner!;
              final transactionReceipt = CustomStudyTransactionReceipt();
              attempt.sqliteReceipt = transactionReceipt;
              final FilteredDeckBuildResult? result;
              try {
                result = await _writeSqliteCustomStudy(
                  actualOwner,
                  id,
                  name,
                  frozen,
                  prepared.targetId ?? Int64.ZERO,
                  newTagsName: frozen.mode == CustomStudyMode.tags
                      ? prepared.targetName
                      : null,
                  admission: CustomStudyMutationAdmission(
                    requireCurrent: require,
                    verifyBeforeWrite: verifyBeforeWrite,
                    transactionReceipt: transactionReceipt,
                    sourceDeckId: id,
                    onCommitted: (generation) =>
                        attempt.sqlCommitGeneration = generation,
                  ),
                );
              } on Object {
                // Only actual storage observation can authorize later fresh
                // requests; exceptions and missing callbacks prove nothing.
                if (transactionReceipt.definitelyNotApplied &&
                    identical(_unconfirmedCustomStudy[profile], attempt)) {
                  _unconfirmedCustomStudy.remove(profile);
                }
                rethrow;
              }
              attempt.acknowledged = true;
              require();
              if (frozen.createsFiltered) {
                final target = result == null
                    ? null
                    : actualOwner.decks.getDeck(result.deckId);
                if (result == null ||
                    result.cardsMoved <= 0 ||
                    target == null ||
                    target.kind is! FilteredDeckKind ||
                    target.name != prepared.targetName ||
                    actualOwner.currentDeckId != result.deckId ||
                    (prepared.targetId != null &&
                        result.deckId != prepared.targetId)) {
                  throw StateError(
                    'Custom Study filtered result could not be confirmed',
                  );
                }
                resultId = result.deckId;
              } else {
                await sourceFingerprint(core, owner, require);
                require();
                resultId = null;
              }
              selectedId = actualOwner.currentDeckId;
              if (transactionReceipt.state !=
                      CustomStudyTransactionState.persistenceConfirmed ||
                  actualOwner.readCustomStudyReceipt(transactionReceipt) !=
                      CustomStudyReceiptReadback.confirmedCurrentPersistence) {
                throw StateError(
                  'Custom Study current persisted physical receipt is unconfirmed',
                );
              }
            }
            require();
            if (identical(_unconfirmedCustomStudy[profile], attempt)) {
              _unconfirmedCustomStudy.remove(profile);
            }
            return CustomStudyExecution(
              changed: true,
              filteredDeckId: resultId,
              selectedDeckId: selectedId,
            );
          });
        },
      );
    }

    Future<String> reviewUnconfirmed(
      bool Function() routeCurrent,
    ) => lease(routeCurrent, (core, owner) async {
      void require() => requireCurrent(routeCurrent);
      final attempt = _unconfirmedCustomStudy[profile];
      if (attempt == null) return 'No unconfirmed Custom Study request.';
      String? source;
      if (core != null) {
        final actual = await core.getDeck(attempt.sourceId);
        require();
        if (actual.id == attempt.sourceId && actual.hasNormal()) {
          source = normalizeDeckName(actual.name);
        }
      } else {
        final actual = owner!.decks.getDeck(attempt.sourceId);
        if (actual != null && actual.kind is NormalDeckKind) {
          source = normalizeDeckName(actual.name);
        }
      }
      require();
      final current = core != null ? await core.getCurrentDeck() : null;
      require();
      final currentId = current?.id ?? owner?.currentDeckId;
      final currentName = current != null
          ? normalizeDeckName(current.name)
          : owner?.decks.getDeck(currentId!)?.name;
      // An actual known SQLite commit requires its exact scoped persisted
      // receipt. A lost (unacknowledged) Core RPC response does not
      // become attributable merely because the same name or delta appears.
      if (owner != null &&
          source == attempt.sourceName &&
          attempt.sqliteReceipt != null) {
        final readback = owner.readCustomStudyReceipt(attempt.sqliteReceipt!);
        require();
        if (readback ==
                CustomStudyReceiptReadback.confirmedCurrentPersistence &&
            identical(_unconfirmedCustomStudy[profile], attempt)) {
          _unconfirmedCustomStudy.remove(profile);
          return 'Custom Study SQL commit known, current persisted receipt matches. No write repeated.';
        }
        if (readback ==
            CustomStudyReceiptReadback.matchingConnectionNotConfirmed) {
          return 'Custom Study SQL commit known; this open connection matches but persistence remains unconfirmed. Close and reopen the original collection, then review again. No write repeated.';
        }
      }
      final originalCoreHandle = core != null &&
          identical(attempt.coreOwner, backendOwner) &&
          identical(attempt.coreLifecycle, collections.pendingCollectionLifecycle) &&
          identical(attempt.coreAdvisoryEpoch, collections.coreAdvisoryEpoch);
      if (core != null &&
          attempt.acknowledged &&
          originalCoreHandle &&
          attempt.coreAfter != null &&
          source == attempt.sourceName) {
        final expected = attempt.coreAfter!;
        try {
          final observed = attempt.command.createsFiltered
              ? await coreFilteredObservation(
                  core,
                  attempt.sourceId,
                  attempt.sourceName,
                  expected.filteredId!,
                  attempt.targetName!,
                  require,
                  previousMembers: attempt.corePreviousMembers,
                )
              : await coreLimitObservation(
                  core,
                  attempt.sourceId,
                  attempt.sourceName,
                  require,
                );
          require();
          if (observed == expected &&
              identical(_unconfirmedCustomStudy[profile], attempt)) {
            _unconfirmedCustomStudy.remove(profile);
            return 'Custom Study acknowledged by the original Core handle; exact current receipt matches. ${observed.counters}. No write repeated.';
          }
        } on Object {
          require();
          // Current readback may no longer match. Never turn an unavailable
          // source or changed receipt into a successful inferred operation.
        }
      }
      final actualSource = core != null
          ? await core.getDeck(attempt.sourceId)
          : null;
      require();
      final previousSource = attempt.coreSourceBefore == null
          ? null
          : Deck.fromBuffer(base64Decode(attempt.coreSourceBefore!));
      final counters = actualSource == null
          ? ''
          : ' Source counters before: day ${previousSource?.common.lastDayStudied}, new ${previousSource?.common.newStudied}, review ${previousSource?.common.reviewStudied}. Current: day ${actualSource.common.lastDayStudied}, new ${actualSource.common.newStudied}, review ${actualSource.common.reviewStudied}.';
      final coreProvenance =
          core != null && !originalCoreHandle
          ? ' The original Core collection lifecycle or advisory epoch ended.'
          : '';
      return 'Custom Study result remains unconfirmed. Current deck: ${currentName ?? 'unavailable'} (ID ${currentId ?? 'unavailable'}).$counters$coreProvenance No write repeated.';
    });

    return CapturedCustomStudyTarget(
      deckId: id,
      isCurrent: collectionCurrent,
      ownerChanges: coreOwned
          ? collections.coreAdvisoryChanges
          : collections.sqliteViewChanges,
      hasCards: hasCards,
      readSelectedDeckId: (routeCurrent) =>
          lease(routeCurrent, (core, owner) async {
            final selected = core != null
                ? (await core.getCurrentDeck()).id
                : owner!.currentDeckId;
            requireCurrent(routeCurrent);
            if (selected <= Int64.ZERO) {
              throw StateError('Invalid selected deck ID');
            }
            return selected;
          }),
      tagOptions: (routeCurrent) => lease(routeCurrent, (core, owner) async {
        void require() => requireCurrent(routeCurrent);
        await sourceFingerprint(core, owner, require);
        require();
        return _customStudyTagOptionsUsing(
          deck,
          core,
          owner,
          requireCurrent: require,
        );
      }),
      hasReviewAheadCards: (days, routeCurrent) =>
          lease(routeCurrent, (core, owner) async {
            void require() => requireCurrent(routeCurrent);
            await sourceFingerprint(core, owner, require);
            require();
            return _customStudyAvailabilityUsing(
              deck,
              days,
              CustomStudyMode.reviewAhead,
              core,
              owner,
              requireCurrent: require,
            );
          }),
      hasForgottenCards: (days, routeCurrent) =>
          lease(routeCurrent, (core, owner) async {
            void require() => requireCurrent(routeCurrent);
            await sourceFingerprint(core, owner, require);
            require();
            return _customStudyAvailabilityUsing(
              deck,
              days,
              CustomStudyMode.forgotten,
              core,
              owner,
              requireCurrent: require,
            );
          }),
      limitDefaults: (routeCurrent) => lease(routeCurrent, (core, owner) async {
        void require() => requireCurrent(routeCurrent);
        await sourceFingerprint(core, owner, require);
        require();
        return _customStudyLimitDefaultsUsing(
          deck,
          core,
          owner,
          requireCurrent: require,
        );
      }),
      prepare: prepare,
      hasUnconfirmed: () => _unconfirmedCustomStudy.containsKey(profile),
      reviewUnconfirmed: reviewUnconfirmed,
    );
  }

  @override
  bool get isCoreStatisticsAvailable => collections.coreOwnsCollection;

  @override
  bool get isLocalStatisticsAvailable =>
      collections.coreOwnsCollection ||
      (collections.isInitialized && collections.storage != null);

  @override
  bool get canModifyMedia =>
      CollectionStatisticsMediaProvider(collections).canModifyMedia;

  @override
  Future<GraphsResponse> loadStatisticsReport({
    String search = '',
    int days = 31,
  }) =>
      CollectionStatisticsMediaProvider(collections)
          .loadStatisticsReport(search: search, days: days);

  @override
  LocalStatisticsRouteAdmission captureLocalStatisticsRoute(
    String? visibleProfileId,
  ) =>
      CollectionStatisticsMediaProvider(collections)
          .captureLocalStatisticsRoute(visibleProfileId);

  @override
  Future<StatisticsReportSnapshot> loadStatisticsSnapshot({
    String search = '',
    int days = 31,
    bool allCalendarHistory = false,
  }) => CollectionStatisticsMediaProvider(collections).loadStatisticsSnapshot(
    search: search,
    days: days,
    allCalendarHistory: allCalendarHistory,
  );

  @override
  Future<GraphPreferences> loadGraphPreferences() =>
      CollectionStatisticsMediaProvider(collections).loadGraphPreferences();

  @override
  Future<void> saveGraphPreferences(GraphPreferences preferences) =>
      CollectionStatisticsMediaProvider(collections)
          .saveGraphPreferences(preferences);

  @override
  Future<MediaCheckResponse> checkMedia() =>
      CollectionStatisticsMediaProvider(collections).checkMedia();

  @override
  Future<void> trashUnusedMedia(List<String> filenames) =>
      CollectionStatisticsMediaProvider(collections)
          .trashUnusedMedia(filenames);

  @override
  Future<int> tagMissingMediaNotes(List<int> noteIds, {required String tag}) =>
      CollectionStatisticsMediaProvider(collections)
          .tagMissingMediaNotes(noteIds, tag: tag);

  @override
  Future<void> emptyMediaTrash() =>
      CollectionStatisticsMediaProvider(collections).emptyMediaTrash();

  @override
  Future<void> restoreMediaTrash() =>
      CollectionStatisticsMediaProvider(collections).restoreMediaTrash();

  @override
  bool get isEmptyCardsAvailable =>
      collections.coreOwnsCollection || collections.storage != null;

  Future<card_rendering.EmptyCardsReport> _localEmptyCards(
    CollectionSqliteStorage storage,
  ) async {
    final result = card_rendering.EmptyCardsReport();
    final types = {
      for (final type in await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      ))
        type.id.value: type,
    };
    final ids = (await storage.getAllNoteIds()).toList()..sort();
    for (final id in ids) {
      final note = await storage.getNote(id);
      if (note == null) throw StateError('Collection changed');
      final type = types[note.notetypeId];
      if (type == null) throw StateError('Missing note type');
      final siblings = (await storage.allCardsOfNote(id)).toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      final fields = note.nonEmptyFields(type.fields);
      if (note.tags.isNotEmpty) fields.add('Tags');
      final clozes = type.isCloze ? clozeNumbersInFields(note.fields) : null;
      final empty = <Int64>[];
      for (final card in siblings) {
        final ord = card.templateIdx;
        // Rendering failures are not evidence that a card is empty.
        final render = const BrowserCardTemplateRenderer().render(
          note: note,
          card: card,
          notetype: type,
          useBrowserFormats: false,
          rejectCustomFilters: true,
        );
        if (!render.isAvailable &&
            !(type.isCloze && render.unavailableReason == 'missing-cloze')) {
          throw StateError('Cannot validate empty cards');
        }
        if (clozes != null
            ? !clozes.any((number) => (number - 1).clamp(0, 499) == ord)
            : !templateRendersWithFields(
                type.templates[ord].config.qFormat,
                fields,
              )) {
          empty.add(card.id);
        }
      }
      if (empty.isNotEmpty) {
        result.notes.add(
          card_rendering.EmptyCardsReport_NoteWithEmptyCards(
            noteId: id,
            cardIds: empty,
            willDeleteNote: empty.length == siblings.length,
          ),
        );
      }
    }
    if (!identical(collections.storage, storage)) {
      throw StateError('Collection changed');
    }
    return result;
  }

  final _emptyCardsTargets =
      Expando<
        ({
          CollectionSqliteStorage storage,
          ProfileId profile,
          Object lifecycle,
          card_rendering.EmptyCardsReport snapshot,
        })
      >();

  @override
  Future<card_rendering.EmptyCardsReport> loadEmptyCards() async {
    if (!collections.coreOwnsCollection) {
      final storage = _storage;
      final profile = collections.openProfileId;
      if (profile == null) throw StateError('No active collection');
      final lifecycle = collections.pendingCollectionLifecycle;
      return collections.withCapturedSqliteCollection(profile, storage, (
        _,
      ) async {
        if (!identical(collections.pendingCollectionLifecycle, lifecycle)) {
          throw StateError('Collection changed');
        }
        final report = await _localEmptyCards(storage);
        if (!identical(collections.pendingCollectionLifecycle, lifecycle)) {
          throw StateError('Collection changed');
        }
        _emptyCardsTargets[report] = (
          storage: storage,
          profile: profile,
          lifecycle: lifecycle,
          snapshot: card_rendering.EmptyCardsReport.fromBuffer(
            report.writeToBuffer(),
          ),
        );
        return report;
      });
    }
    return collections.withCoreCollection((backend, _) {
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );
      return services.getEmptyCards();
    });
  }

  @override
  Future<int> deleteEmptyCards(
    card_rendering.EmptyCardsReport report, {
    required bool preserveNotes,
  }) async => (await deleteEmptyCardsWithReceipt(
    report,
    preserveNotes: preserveNotes,
  )).count;

  @override
  Future<EmptyCardsDeletionResult> deleteEmptyCardsWithReceipt(
    card_rendering.EmptyCardsReport report, {
    required bool preserveNotes,
  }) async {
    if (!collections.coreOwnsCollection) {
      final target = _emptyCardsTargets[report];
      if (target == null || !_sameEmptyCardsPreview(target.snapshot, report)) {
        throw StateError('Empty-card report changed; reload before deleting.');
      }
      final storage = target.storage;
      bool currentOwner() =>
          identical(collections.storage, storage) &&
          collections.openProfileId == target.profile &&
          identical(collections.pendingCollectionLifecycle, target.lifecycle);
      return collections.withCapturedSqliteCollection(target.profile, storage, (
        _,
      ) async {
        Future<card_rendering.EmptyCardsReport> validate() async {
          if (!currentOwner()) throw StateError('Collection changed');
          final current = await _localEmptyCards(storage);
          if (!currentOwner() ||
              !_sameEmptyCardsPreview(target.snapshot, current)) {
            throw StateError(
              'Empty-card report changed; reload before deleting.',
            );
          }
          return current;
        }

        final preview = await validate();
        if (preview.notes.every(
          (note) =>
              note.cardIds.length <=
              (preserveNotes && note.willDeleteNote ? 1 : 0),
        )) {
          return EmptyCardsDeletionResult(count: 0, isCurrent: currentOwner);
        }

        var count = 0;
        var persistenceUnconfirmed = false;
        CollectionUndoReceipt? receipt;
        await storage.runUndoableCollectionOperation(
          label: 'Delete Cards',
          operation: CollectionUndoOperation.deleteCards,
          onReceipt: (value) => receipt = value,
          onPersistenceUnconfirmed: () => persistenceUnconfirmed = true,
          verifyBeforeCommit: () {
            if (!currentOwner()) throw StateError('Collection changed');
          },
          apply: () async {
            final current = await validate();
            if (!currentOwner()) throw StateError('Collection changed');
            if (!storage.canCaptureEmptyCardDeletionGraves) {
              throw StateError(
                'Collection schema cannot safely undo card deletion',
              );
            }
            for (final note in current.notes) {
              final keep = preserveNotes && note.willDeleteNote;
              for (final id in note.cardIds.skip(keep ? 1 : 0)) {
                await storage.removeCard(id);
                storage.addDeletionGrave(id, note: false);
                count++;
              }
              if (!keep && note.willDeleteNote) {
                await storage.removeNote(note.noteId);
                storage.addDeletionGrave(note.noteId, note: true);
              }
            }
          },
        );
        final committed = receipt;
        if (committed == null) {
          return EmptyCardsDeletionResult(
            count: count,
            isCurrent: currentOwner,
            persistenceUnconfirmed: persistenceUnconfirmed,
          );
        }
        return EmptyCardsDeletionResult(
          count: count,
          isCurrent: currentOwner,
          canUndo: () => currentOwner() && storage.ownsUndoReceipt(committed),
          undo: (routeIsCurrent) async {
            bool valid() => routeIsCurrent() && currentOwner();
            if (!valid()) return EmptyCardsUndoOutcome.unavailable;
            return collections.withCapturedSqliteCollection(
              target.profile,
              storage,
              (_) async {
                var persistenceUnconfirmed = false;
                final applied = await storage.undoCollectionReceipt(
                  committed,
                  ownerIsCurrent: valid,
                  onPersistenceUnconfirmed: () => persistenceUnconfirmed = true,
                );
                if (!applied) return EmptyCardsUndoOutcome.unavailable;
                return persistenceUnconfirmed
                    ? EmptyCardsUndoOutcome.persistenceUnconfirmed
                    : EmptyCardsUndoOutcome.applied;
              },
            );
          },
        );
      });
    }
    final changes = await collections.withCoreCollection((backend, _) async {
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );
      // Keep validation and removal under one exclusive lease. Otherwise an
      // intervening collection edit could invalidate either the preview or
      // the preserve-last-card decision after it was checked.
      final currentReport = await services.getEmptyCards();
      if (!_sameEmptyCardsPreview(report, currentReport)) {
        throw StateError('Empty-card report changed; reload before deleting.');
      }
      final cardIds = [
        for (final note in currentReport.notes)
          ...((preserveNotes && note.willDeleteNote)
              ? note.cardIds.skip(1)
              : note.cardIds),
      ];
      if (cardIds.isEmpty) return collection_proto.OpChangesWithCount();
      return services.removeCards(cards.RemoveCardsRequest(cardIds: cardIds));
    }, exclusive: true);
    return EmptyCardsDeletionResult(count: changes.count);
  }

  CollectionDeckPickerRepository(
    this.collections, {
    this.exportDeckHandler,
    this.importFileHandler,
    this.databaseCheckCapacityProbe,
  });

  final CollectionRuntime collections;
  final Future<DatabaseCheckVolumeCapacity> Function(CollectionRuntime runtime)?
  databaseCheckCapacityProbe;
  final Future<TextExportArtifact> Function(
    DeckPickerExportDeckRequest request,
  )?
  exportDeckHandler;
  final Future<String> Function(
    ImportFile file, {
    void Function(ImportProgress progress)? onProgress,
  })?
  importFileHandler;

  Int64? _coreCurrentStudyDeckId;
  String? _coreCurrentStudyDeckName;
  bool _coreCurrentStudyDeckFiltered = false;
  bool? _coreFsrsHealthCheck;
  int _coreCurrentCollectionDay = 0;
  Int64? _coreDeckOptionsDeckId;
  collection_proto.UndoStatus? _coreUndoStatus;
  int _coreUndoGeneration = 0;
  int _coreUndoStatusEpoch = 0;

  CoreCollectionServices _coreServices(CoreBackendTransport backend) =>
      CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );

  Future<void> _refreshCoreUndoStatus({bool mutation = false}) async {
    if (!collections.coreOwnsCollection) return;
    final epoch = _coreUndoStatusEpoch;
    collection_proto.UndoStatus? status;
    try {
      status = await collections.withCoreCollection(
        (backend, _) => _coreServices(backend).getUndoStatus(),
      );
    } on Object {
      status = mutation
          ? collection_proto.UndoStatus(undo: 'Collection operation')
          : null;
    }
    if (epoch != _coreUndoStatusEpoch) return;
    _coreUndoStatus = status;
    if (mutation) _coreUndoGeneration++;
  }

  @override
  CommittedCollectionReopen? committedImportRecoveryFor(String? profileId) =>
      collections.committedImportRecoveryFor(profileId);

  @override
  Stream<CommittedCollectionReopen> get committedImportRecoveryChanges =>
      collections.committedReopenChanges;

  @override
  Future<bool> reopenCommittedImport(
    CommittedCollectionReopen recovery, {
    required bool Function() stillCurrent,
  }) {
    if (!collections.ownsPendingCommittedReopen(recovery)) {
      return Future.value(false);
    }
    return recovery.reopen(
      stillCurrent: stillCurrent,
      invalidateUndo: _clearUndoAfterCollectionReplacement,
    );
  }

  void _clearUndoAfterCollectionReplacement() {
    _coreUndoStatusEpoch++;
    _coreUndoGeneration++;
    _coreUndoStatus = collection_proto.UndoStatus();
  }

  /// Clears any cached undo entries after a collection backup replaces data.
  Future<void> invalidateUndoAfterCollectionRestore() async {
    if (!collections.coreOwnsCollection) return;
    _clearUndoAfterCollectionReplacement();
    await _refreshCoreUndoStatus();
  }

  @override
  bool Function() captureImportTarget() {
    final profileId = collections.openProfileId;
    final backend = collections.coreBackend;
    final storage = collections.storage;
    return () =>
        profileId != null &&
        profileId == collections.openProfileId &&
        identical(backend, collections.coreBackend) &&
        identical(storage, collections.storage);
  }

  @override
  bool get canImportFiles =>
      importFileHandler != null ||
      (collections.coreOwnsCollection || collections.storage != null);

  @override
  bool get canImportPackages =>
      (collections.coreOwnsCollection && importFileHandler != null) ||
      (importFileHandler != null &&
          collections.storage?.supportsApkgImport == true);

  @override
  bool get canImportCollectionPackages =>
      collections.coreOwnsCollection && importFileHandler != null;

  @override
  Future<String> importFile(
    ImportFile file, {
    void Function(ImportProgress progress)? onProgress,
  }) {
    if (file.name.toLowerCase().endsWith('.colpkg') &&
        !canImportCollectionPackages) {
      return Future.error(
        UnsupportedError(
          'Collection package import is not supported by this host.',
        ),
      );
    }
    if (file.kind == ImportFileKind.ankiPackage && !canImportPackages) {
      return Future.error(
        UnsupportedError('Package import is not supported by this host.'),
      );
    }
    final handler = importFileHandler;
    if (handler == null) {
      // PARTIAL: import needs both Core's import/export service and a host file
      // adapter. Do not report a successful import while either is absent.
      return Future.error(
        UnsupportedError('Collection import service is not configured.'),
      );
    }
    return handler(file, onProgress: onProgress);
  }

  @override
  Future<String?> importCsv(
    ImportFile file, {
    required Future<import_proto.CsvMetadata?> Function(
      import_proto.CsvMetadata metadata, {
      required Future<import_proto.CsvMetadata> Function(
        import_proto.CsvMetadata_Delimiter delimiter,
      )
      refreshPreview,
    })
    configure,
    void Function(ImportProgress progress)? onProgress,
  }) async {
    if (collections.coreOwnsCollection) {
      return _coreFlows.importCsv(
        file,
        configure: configure,
        onProgress: onProgress,
      );
    }
    return importLocalCsvWithPreview(
      file,
      configure: (initial, {required refreshPreview}) => configure(
        initial.metadata,
        refreshPreview: (delimiter) async =>
            (await refreshPreview(delimiter)).metadata,
      ),
      onProgress: onProgress,
    );
  }

  @override
  bool get usesLocalCsv => !collections.coreOwnsCollection;

  @override
  Future<String?> importLocalCsvWithPreview(
    ImportFile file, {
    required DeckPickerLocalCsvConfigure configure,
    void Function(ImportProgress progress)? onProgress,
  }) async {
    if (!file.isDelimitedText) {
      throw UnsupportedError(
        'Only CSV, TSV and TXT imports are supported in this collection.',
      );
    }
    final profile = collections.openProfileId;
    final storage = collections.storage;
    if (profile == null || storage == null || !usesLocalCsv) {
      throw StateError('No local collection is open.');
    }
    final lifecycle = collections.pendingCollectionLifecycle;
    void requireOriginalCollection() {
      if (!identical(lifecycle, collections.pendingCollectionLifecycle) ||
          collections.openProfileId != profile ||
          !identical(collections.storage, storage) ||
          !usesLocalCsv) {
        throw StateError('The active collection changed.');
      }
    }

    final approvedDecks = Map<String, Int64>.unmodifiable(storage.csvDecks);
    final bytes = await _readLocalCsvFile(file);
    requireOriginalCollection();
    final initialDocument = parseLocalCsvDocument(
      bytes,
      localCsvDelimiterForFile(file.name, const {}),
    );
    final notetypeIds = await storage.getAllNotetypeIds();
    requireOriginalCollection();
    final notetypes = await storage.getNotetypesByIds(notetypeIds);
    requireOriginalCollection();
    if (notetypes.isEmpty) {
      throw StateError('The collection has no note types.');
    }
    final configuredNotetypeId = storage.readCollectionConfigInt64('curModel');
    final configuredNotetype = configuredNotetypeId == null
        ? null
        : notetypes.where((type) => type.id.value == configuredNotetypeId);
    final defaultNotetype =
        configuredNotetype?.firstOrNull ??
        notetypes.where((type) => type.id.value == Int64.ONE).firstOrNull ??
        (List.of(notetypes)..sort(
              (left, right) =>
                  left.name.toLowerCase().compareTo(right.name.toLowerCase()),
            ))
            .first;
    final defaultDeck = storage.currentDeckId;
    final typeMap = {
      for (final type in notetypes)
        type.name: (type.id.value, type.fields.length),
    };
    final typeIndex = LocalCsvNotetypeIndex(typeMap);
    final approvedCatalog = {
      for (final type in notetypes)
        type.id: List<int>.unmodifiable(type.toProto().writeToBuffer()),
    };

    DeckPickerCsvPreview preview(LocalCsvDocument document) {
      var widest = defaultNotetype;
      CsvDestinationError? firstIssue;
      final typeColumn = document.directiveColumn('notetype');
      if (typeColumn != null) {
        final selectedIds = <Int64>{};
        for (final (i, row) in document.rows.indexed) {
          final target = typeIndex.resolve(
            typeColumn <= row.length ? row[typeColumn - 1] : '',
          );
          if (target == null) {
            firstIssue ??= CsvDestinationError(
              i + 1,
              'Unknown note type on CSV data row ${i + 1}.',
            );
          } else {
            selectedIds.add(target.$1);
          }
        }
        final selected = notetypes.where((t) => selectedIds.contains(t.id.value));
        if (selected.isNotEmpty) {
          widest = selected.reduce(
            (a, b) => a.fields.length >= b.fields.length ? a : b,
          );
        }
      }
      final deckColumn = document.directiveColumn('deck');
      if (deckColumn != null) {
        for (final (i, row) in document.rows.indexed) {
          if (firstIssue != null && firstIssue.row < i + 1) break;
          try {
            localCsvResolveRowDeck(
              localCsvRowDeckName(row, deckColumn),
              approvedDecks,
              i + 1,
            );
          } on CsvDestinationError catch (error) {
            firstIssue = error;
            break;
          }
        }
      }
      final metadata = buildLocalCsvMetadata(
        document,
        delimiter: document.delimiter,
        notetypeId: widest.id.value,
        deckId: defaultDeck,
        fieldCount: widest.fields.length,
      );
      return (metadata: metadata, rowIssue: firstIssue);
    }

    LocalCsvDocument withDelimiter(import_proto.CsvMetadata_Delimiter delimiter) =>
        parseLocalCsvDocument(
          bytes,
          delimiter,
          honorSeparatorDirective: false,
          detectDelimiterOnFailure: false,
        );

    final approved = await configure(
      preview(initialDocument),
      refreshPreview: (nextDelimiter) async {
        requireOriginalCollection();
        return preview(withDelimiter(nextDelimiter));
      },
    );
    if (approved == null) return null;
    requireOriginalCollection();
    final result = await collections.withCapturedSqliteCollection(
      profile,
      storage,
      (storage) async {
        requireOriginalCollection();
        final document = withDelimiter(approved.delimiter);
        final rowIssue = preview(document).rowIssue;
        if (rowIssue != null) throw rowIssue;
        final columnCount = document.rows
            .map((row) => row.length)
            .reduce((left, right) => left > right ? left : right);
        _validateLocalCsvMetadata(approved, columnCount);
        final selectedTypes = await storage.getNotetypesByIds([
          NotetypeId(approved.globalNotetype.id),
        ]);
        if (selectedTypes.isEmpty) throw ArgumentError('Choose a valid note type.');
        final notetype = selectedTypes.single;
        final fields = approved.globalNotetype.fieldColumns;
        if (fields.length != notetype.fields.length) {
          throw ArgumentError(
            'CSV field mapping does not match the selected note type.',
          );
        }
        final deckColumn = document.directiveColumn('deck');
        final (notes, destinations) = localCsvBatch(
          document,
          approved,
          approvedDecks,
          typeMap,
          typeIndex: typeIndex,
        );
        onProgress?.call(ImportProgress(completed: 0));
        requireOriginalCollection();
        return storage.importNotesAtomically(
          notes,
          deckId: approved.deckId,
          expectedCsvNotetypes: document.directiveColumn('notetype') == null
              ? null
              : approvedCatalog,
          rowDeckIds: deckColumn == null ? null : destinations,
          expectedCsvDeckNames: deckColumn == null
              ? null
              : [
                  for (final row in document.rows)
                    localCsvRowDeckName(row, deckColumn),
                ],
          mappedFieldIndexes: {
            for (var index = 0; index < fields.length; index++)
              if (fields[index] > 0) index,
          },
          updateTags: approved.tagsColumn > 0,
          guidValuesToMatch: localCsvGuidValuesToMatch(document, approved),
          dupeResolution: approved.dupeResolution,
          matchScope: document.directiveColumn('deck') == null
              ? approved.matchScope
              : import_proto.CsvMetadata_MatchScope.NOTETYPE_AND_DECK,
        );
      },
    );
    onProgress?.call(ImportProgress(completed: 1, total: 1));
    return '${result.added} new, ${result.updated} updated';
  }

  CoreCollectionFlows get _coreFlows => CoreCollectionFlows(collections);

  @override
  bool get canSync =>
      _coreFlows.isAvailable && collections.openProfileId != null;

  String get _profile =>
      collections.openProfileId?.value ?? (throw StateError('Profile closed'));
  final _sessions = Expando<(String, String)>();
  sync_proto.SyncAuth _checked(sync_proto.SyncAuth auth) {
    if (_sessions[auth] != (_profile, requireSyncEndpoint(auth.endpoint))) {
      throw StateError('Sign in again for the current profile and server');
    }
    return auth;
  }

  @override
  Future<sync_proto.SyncAuth> loginAt({
    required String endpoint,
    required String username,
    required String password,
  }) async {
    final profile = _profile;
    final server = requireSyncEndpoint(endpoint);
    final auth = await _coreFlows.login(
      username: username,
      password: password,
      endpoint: server,
    );
    _sessions[auth] = (profile, server);
    return _checked(auth);
  }

  @override
  Future<sync_proto.SyncAuth> login({
    required String username,
    required String password,
  }) async => throw StateError('Explicit server required');

  SyncAuthStore get _syncAuthStore => SyncAuthStore(profile: _profile);

  @override
  Future<sync_proto.SyncAuth?> loadSavedAuth() async {
    final profile = _profile;
    final auth = await _syncAuthStore.read();
    if (auth == null) return null;
    _sessions[auth] = (profile, requireSyncEndpoint(auth.endpoint));
    return _checked(auth);
  }

  @override
  Future<void> saveAuth(sync_proto.SyncAuth auth) =>
      _syncAuthStore.write(_checked(auth));

  @override
  Future<void> clearSavedAuth() => _syncAuthStore.clear();

  @override
  Future<sync_proto.SyncStatusResponse> status(sync_proto.SyncAuth auth) =>
      _coreFlows.status(_checked(auth));

  @override
  Future<void> backupBeforeTransfer(sync_proto.SyncAuth auth) async {
    _checked(auth);
    if (!await _coreFlows.createBackup(force: true)) {
      throw StateError('Backup failed');
    }
    _checked(auth);
  }

  @override
  Future<void> abortSync() => _coreFlows.abortSync();

  @override
  Future<void> abortMediaSync() => _coreFlows.abortMediaSync();

  @override
  Future<sync_proto.MediaSyncStatusResponse> mediaSyncStatus() =>
      _coreFlows.mediaSyncStatus();

  @override
  Future<sync_proto.SyncCollectionResponse> syncCollection(
    sync_proto.SyncAuth auth,
  ) => _coreFlows.syncCollection(_checked(auth));

  @override
  Future<void> fullUploadOrDownload(
    sync_proto.SyncAuth auth, {
    required bool upload,
    int? serverUsn,
  }) => _coreFlows.fullUploadOrDownload(
    _checked(auth),
    upload: upload,
    serverUsn: serverUsn,
  );

  @override
  int get currentCollectionDay => collections.coreOwnsCollection
      ? _coreCurrentCollectionDay
      : _storage.timingTodayForNow().daysElapsed.toInt();

  @override
  Future<DatabaseCheckResult> checkDatabase({
    required void Function(DatabaseCheckProgress progress) onProgress,
  }) => collections.coreOwnsCollection
      ? _checkCoreDatabase(onProgress)
      : _storage.checkDatabase(onProgress: onProgress);

  @override
  CapturedDatabaseCheck? captureDatabaseCheckTarget() =>
      captureDatabaseCheckCapacityTarget()?.check;

  @override
  CapturedDatabaseCheckTarget? captureDatabaseCheckCapacityTarget() {
    final profileId = collections.openProfileId;
    if (profileId == null) return null;
    if (collections.coreOwnsCollection) {
      final owner = collections.coreBackend;
      if (owner == null) return null;
      bool isCurrent() =>
          collections.coreOwnsCollection &&
          identical(collections.coreBackend, owner) &&
          collections.openProfileId == profileId;
      return CapturedDatabaseCheckTarget(
        isCurrent: isCurrent,
        readCapacity: _readDatabaseCheckCapacity,
        check: ({required onProgress}) => _checkCoreDatabase(
          onProgress,
          validateTarget: (current) {
            if (!identical(current, owner) || !isCurrent()) {
              throw StateError('The active collection changed.');
            }
          },
        ),
      );
    }
    final storage = collections.storage;
    if (storage == null) return null;
    bool isCurrent() =>
        !collections.coreOwnsCollection &&
        identical(collections.storage, storage) &&
        collections.openProfileId == profileId;
    return CapturedDatabaseCheckTarget(
      isCurrent: isCurrent,
      readCapacity: _readDatabaseCheckCapacity,
      check: ({required onProgress}) {
        if (!isCurrent()) {
          throw StateError('The active collection changed.');
        }
        return storage.checkDatabase(onProgress: onProgress);
      },
    );
  }

  Future<DatabaseCheckVolumeCapacity> _readDatabaseCheckCapacity() async {
    final probe = databaseCheckCapacityProbe;
    if (probe != null) return probe(collections);

    final measured = await readAndroidCollectionVolumeCapacity(collections);
    // A browser's quota is not capacity on the collection's filesystem.
    // Other platforms need their own same-volume read-only adapters.
    return measured == null
        ? (
            collectionBytes: null,
            availableBytes: null,
            source: DatabaseCheckCapacitySource.unknown,
          )
        : (
            collectionBytes: BigInt.from(measured.collectionBytes),
            availableBytes: BigInt.from(measured.availableBytes),
            source: DatabaseCheckCapacitySource.collectionVolume,
          );
  }

  Future<DatabaseCheckResult> _checkCoreDatabase(
    void Function(DatabaseCheckProgress progress) onProgress, {
    void Function(Object backend)? validateTarget,
  }) => collections.withCoreCollection((backend, _) async {
    validateTarget?.call(backend);
    const serviceId = CoreCollectionServices.backendCollectionServiceId;
    var checkComplete = false;
    final check = backend
        .runServiceMethod(
          serviceId,
          CoreCollectionServices.backendCollectionCheckDatabaseMethodId,
          Empty().writeToBuffer(),
        )
        .whenComplete(() => checkComplete = true);
    while (!checkComplete) {
      try {
        final bytes = await backend.runServiceMethod(
          serviceId,
          CoreCollectionServices.backendCollectionLatestProgressMethodId,
          Empty().writeToBuffer(),
          allowConcurrent: true,
        );
        final progress = collection_proto.Progress.fromBuffer(bytes);
        if (progress.hasDatabaseCheck()) {
          final databaseCheck = progress.databaseCheck;
          onProgress(
            DatabaseCheckProgress(
              DatabaseCheckStage.integrity,
              current: databaseCheck.stageCurrent,
              total: databaseCheck.stageTotal,
              stageLabel: databaseCheck.stage,
            ),
          );
        }
      } catch (_) {
        // Progress polling is advisory; the check operation owns its result.
      }
      if (!checkComplete) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
    return DatabaseCheckResult.fromCoreProblems(
      collection_proto.CheckDatabaseResponse.fromBuffer(await check).problems,
    );
  });

  @override
  Future<TextExportArtifact> exportDeck(
    DeckPickerExportDeckRequest request,
  ) async {
    final handler = exportDeckHandler;
    if (handler == null) {
      throw UnsupportedError('Deck export service is not configured.');
    }
    if (collections.coreOwnsCollection &&
        request.format == DeckPickerExportFormat.collection) {
      _coreUndoStatusEpoch++;
      _coreUndoGeneration++;
      _coreUndoStatus = collection_proto.UndoStatus();
      try {
        return await handler(request);
      } finally {
        // ExportCollectionPackage closes Core's collection. Refresh the undo
        // state after it is reopened. The generation was advanced before
        // starting the export so pending actions cannot replay stale IDs.
        await _refreshCoreUndoStatus();
      }
    }
    return handler(request);
  }

  @override
  Future<NewNoteEditorPort> selectDeckAndCreateNewNotePort(
    DeckPickerDeck deck,
  ) async {
    final id = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      final tree = await _coreFlows.deckTree();
      if (!_containsCoreDeck(tree, id)) {
        throw StateError('deck not found: $id');
      }
      await _setCoreCurrentDeck(id, name: deck.name, filtered: deck.filtered);
      return CollectionCardBrowserController(
        collections,
        selectedNewNoteDeckId: () => id,
      );
    }
    final storage = _storage;
    if (storage.decks.getDeck(id) == null) {
      throw StateError('deck not found: $id');
    }
    await storage.selectDeck(id);
    return CollectionCardBrowserController(
      collections,
      selectedNewNoteDeckId: () => id,
    );
  }

  bool _containsCoreDeck(DeckTreeNode root, Int64 id) =>
      root.deckId == id ||
      root.children.any((child) => _containsCoreDeck(child, id));

  @override
  Future<NewNoteEditorPort> createNewNotePortForCurrentDeck({
    Int64? selectedDeckId,
  }) => Future.value(
    CollectionCardBrowserController(
      collections,
      selectedNewNoteDeckId: () => selectedDeckId ?? Int64.ZERO,
    ),
  );

  @override
  Future<void> selectDeckForBrowse(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      final tree = await _coreFlows.deckTree();
      if (!_containsCoreDeck(tree, id)) {
        throw StateError('deck not found: $id');
      }
      await _setCoreCurrentDeck(id, name: deck.name, filtered: deck.filtered);
      return;
    }
    if (_storage.decks.getDeck(id) == null) {
      throw StateError('deck not found: $id');
    }
    await _storage.selectDeck(id);
  }

  CollectionSqliteStorage get _storage {
    final storage = collections.storage;
    if (storage == null || !collections.isInitialized) {
      throw StateError(collections.sqliteStorageUnavailableMessage);
    }
    return storage;
  }

  @override
  int? get currentDeckId {
    if (collections.coreOwnsCollection) return null;
    final storage = collections.storage;
    if (storage == null || !collections.isInitialized) return null;
    final id = storage.currentDeckId;
    return storage.decks.getDeck(id) == null ? 1 : id.toInt();
  }

  @override
  bool get scheduleRemindersEnabled => true;

  @override
  FilteredDeckOptions get newFilteredDeckOptions {
    final now = DateTime.now();
    final storage = collections.storage;
    final deck =
        !collections.coreOwnsCollection &&
            collections.isInitialized &&
            storage != null
        ? storage.decks.getDeck(storage.currentDeckId)
        : null;
    final defaultSearch = collections.coreOwnsCollection
        ? (_coreCurrentStudyDeckName == null || _coreCurrentStudyDeckFiltered
              ? ''
              : deckSearch(_coreCurrentStudyDeckName!))
        : deck == null || deck.kind is FilteredDeckKind
        ? ''
        : deckSearch(deck.name);
    final defaultName =
        'Filtered Deck ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return FilteredDeckOptions(
      name: defaultName,
      title: defaultName,
      filter1State: SearchTermState(
        search: defaultSearch.isEmpty ? '' : '$defaultSearch is:due',
        limit: '100',
        index: 1,
      ),
      filter2State: SearchTermState(
        search: defaultSearch.isEmpty ? '' : '$defaultSearch is:new',
        limit: '20',
        index: 6,
      ),
      delayAgain: '60',
      delayHard: '600',
    );
  }

  @override
  List<FilteredDeckOrderOption> get filteredDeckOrderOptions => const [
    FilteredDeckOrderOption(orderNumber: 0, label: 'Oldest reviewed first'),
    FilteredDeckOrderOption(orderNumber: 1, label: 'Random'),
    FilteredDeckOrderOption(orderNumber: 2, label: 'Intervals ascending'),
    FilteredDeckOrderOption(orderNumber: 3, label: 'Intervals descending'),
    FilteredDeckOrderOption(orderNumber: 4, label: 'Lapses'),
    FilteredDeckOrderOption(orderNumber: 5, label: 'Added'),
    FilteredDeckOrderOption(orderNumber: 6, label: 'Due'),
    FilteredDeckOrderOption(orderNumber: 7, label: 'Reverse added'),
    FilteredDeckOrderOption(orderNumber: 8, label: 'Retrievability ascending'),
    FilteredDeckOrderOption(orderNumber: 9, label: 'Retrievability descending'),
    FilteredDeckOrderOption(orderNumber: 10, label: 'Relative overdueness'),
  ];

  @override
  Future<List<DeckPickerDeck>> loadDecks() async {
    if (collections.coreOwnsCollection) {
      final tree = await _coreFlows.deckTree();
      final currentDeck = await collections.withCoreCollection((backend, _) {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        return services.getCurrentDeck();
      });
      _coreCurrentStudyDeckId = currentDeck.id;
      _coreCurrentStudyDeckName = currentDeck.name;
      _coreCurrentStudyDeckFiltered = currentDeck.hasFiltered();
      // Deck tree rendering does not depend on the optional undo toolbar
      // status, so keep the picker available if that RPC is unavailable.
      await _refreshCoreUndoStatus();
      return collections.withCoreCollection((backend, _) {
        final services = _coreServices(backend);
        return Future.wait(
          tree.children.map((node) => _projectCore(node, '', services)),
        );
      });
    }
    final tree = await _storage.deckTreeForNow();
    return tree.children.map((node) => _project(node, '')).toList();
  }

  Future<DeckPickerDeck> _projectCore(
    DeckTreeNode node,
    String parentName,
    CoreCollectionServices services,
  ) async {
    final name = parentName.isEmpty ? node.name : '$parentName::${node.name}';
    final id = node.deckId;
    final hasBuried = (await services.searchCards(
      '${deckSearch(name)} is:buried',
    )).ids.isNotEmpty;
    final children = await Future.wait(
      node.children.map((child) => _projectCore(child, name, services)),
    );
    return DeckPickerDeck(
      id: id.toInt(),
      exactId: id,
      name: name,
      newCount: node.newCount,
      learningCount: node.learnCount,
      reviewCount: node.reviewCount,
      collapsed: node.collapsed,
      filtered: node.filtered,
      hasBuried: hasBuried,
      children: children,
    );
  }

  DeckPickerDeck _project(DeckTreeNode node, String parentName) {
    final name = parentName.isEmpty ? node.name : '$parentName::${node.name}';
    final id = node.deckId;
    return DeckPickerDeck(
      id: id.toInt(),
      exactId: id,
      name: name,
      newCount: node.newCount,
      learningCount: node.learnCount,
      reviewCount: node.reviewCount,
      collapsed: node.collapsed,
      filtered: node.filtered,
      hasBuried: _storage.deckHasBuriedCards(id),
      children: node.children
          .map((child) => _project(child, name))
          .toList(growable: false),
    );
  }

  @override
  Future<void> selectDeck(int deckId) async {
    if (collections.coreOwnsCollection) {
      await _setCoreCurrentDeck(Int64(deckId));
      return;
    }
    final id = Int64(deckId);
    if (_storage.decks.getDeck(id) == null) {
      throw StateError('deck not found: $deckId');
    }
    await _storage.selectDeck(id);
  }

  @override
  Future<void> study(int deckId) async {
    throw UnsupportedError('Study requires the exact deck selection.');
  }

  @override
  Int64? get currentStudyDeckId {
    if (collections.coreOwnsCollection) return _coreCurrentStudyDeckId;
    final storage = collections.storage;
    if (storage == null || !collections.isInitialized) return null;
    final id = storage.currentDeckId;
    return storage.decks.getDeck(id) == null ? null : id;
  }

  @override
  Future<void> selectStudyDeck(DeckPickerDeck deck) {
    final id = deck.exactId ?? Int64(deck.id);
    return collections.coreOwnsCollection
        ? _setCoreCurrentDeck(id, name: deck.name, filtered: deck.filtered)
        : _storage.selectDeck(id);
  }

  Future<void> _setCoreCurrentDeck(
    Int64 id, {
    String? name,
    bool? filtered,
  }) async {
    final current = await collections.withCoreCollection((backend, _) async {
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );
      await services.setCurrentDeck(deck_proto.DeckId(did: id));
      if (name != null && filtered != null) return null;
      return services.getDeck(id);
    });
    _coreCurrentStudyDeckId = id;
    _coreCurrentStudyDeckName = name ?? current?.name;
    _coreCurrentStudyDeckFiltered = filtered ?? current?.hasFiltered() ?? false;
  }

  @override
  ReviewerSessionController createReviewSession(DeckPickerDeck deck) {
    final id = deck.exactId ?? Int64(deck.id);
    if (!collections.coreOwnsCollection && _storage.decks.getDeck(id) == null) {
      throw StateError('deck not found: $id');
    }
    return CollectionReviewerSessionController(collections, id);
  }

  @override
  Future<void> toggleDeckExpand(int deckId) async {
    final captured = captureDeckCollapse(
      Int64(deckId),
      visibleProfileId: collections.openProfileId?.value,
    );
    if (captured == null) {
      throw StateError('Deck collapse collection changed');
    }
    await captured.toggle(() => true);
  }

  @override
  CapturedDeckCollapse? captureDeckCollapse(
    Int64 deckId, {
    required String? visibleProfileId,
  }) {
    final current = captureCompactToolbarOwner(visibleProfileId);
    final profile = collections.openProfileId;
    final coreOwned = collections.coreOwnsCollection;
    final backendOwner = collections.coreBackend;
    final storageOwner = collections.storage;
    if (deckId <= Int64.ZERO ||
        current == null ||
        profile == null ||
        (coreOwned ? backendOwner == null : storageOwner == null)) {
      return null;
    }

    return CapturedDeckCollapse(
      ownerCurrent: current,
      toggle: (routeCurrent) async {
        void requireCurrent() {
          if (!current() || !routeCurrent()) {
            throw StateError('Deck collapse collection or route changed');
          }
        }

        requireCurrent();
        if (coreOwned) {
          final undoEpoch = _coreUndoStatusEpoch;
          await collections.withCoreCollection((backend, _) async {
            requireCurrent();
            if (!identical(backend, backendOwner)) {
              throw StateError('Deck collapse Core owner changed');
            }
            final services = _coreServices(backend);
            var attempted = false;
            try {
              final deck = await services.getDeck(deckId);
              requireCurrent();
              if (deck.id != deckId || !deck.hasCommon()) {
                throw StateError('Deck collapse target changed: $deckId');
              }
              final collapsed = !deck.common.studyCollapsed;
              // One serialized read/modify/write turn. No scheduler tree read,
              // no separate mutation lease, and no retry on a lost response.
              attempted = true;
              await services.setDeckCollapsed(
                deck_proto.SetDeckCollapsedRequest(
                  deckId: deckId,
                  collapsed: collapsed,
                  scope: deck_proto.SetDeckCollapsedRequest_Scope.REVIEWER,
                ),
              );
              requireCurrent();
              final confirmed = await services.getDeck(deckId);
              requireCurrent();
              if (confirmed.id != deckId ||
                  !confirmed.hasCommon() ||
                  confirmed.common.studyCollapsed != collapsed) {
                throw StateError('Deck collapse write not confirmed: $deckId');
              }
              // Only an actual status response can populate the cache.
              // This status read is still within the original exclusive lease.
              collection_proto.UndoStatus? status;
              try {
                status = await services.getUndoStatus();
              } on Object {
                status = null;
              }
              requireCurrent();
              if (undoEpoch == _coreUndoStatusEpoch) {
                _coreUndoStatus = status;
                _coreUndoGeneration++;
              }
            } on Object {
              // A dispatched write whose acknowledgement/readback is lost is
              // not a pre-write rejection. Never replay it or offer a stale
              // undo head. Invalidate only the original actual owner cache.
              if (attempted &&
                  current() &&
                  identical(collections.coreBackend, backendOwner) &&
                  undoEpoch == _coreUndoStatusEpoch) {
                _coreUndoStatus = null;
                _coreUndoGeneration++;
              }
              rethrow;
            }
          }, exclusive: true);
          requireCurrent();
          return;
        }

        await collections.withCapturedSqliteCollection(profile, storageOwner!, (
          storage,
        ) async {
          requireCurrent();
          if (!identical(storage, storageOwner)) {
            throw StateError('Deck collapse SQLite owner changed');
          }
          await storage.toggleDeckStudyCollapsed(
            deckId,
            requireCurrent: requireCurrent,
          );
          requireCurrent();
        });
        requireCurrent();
      },
    );
  }

  @override
  Future<void> performAction(DeckPickerAction action, Int64 deckId) async {
    if (collections.coreOwnsCollection) {
      if (action == DeckPickerAction.rebuildFilteredDeck) {
        final result = await collections.withCoreCollection(
          (backend, _) => _coreServices(backend).rebuildFilteredDeck(deckId),
        );
        if (result.count > 0 ||
            result.changes.card ||
            result.changes.deck ||
            result.changes.studyQueues) {
          await _refreshCoreUndoStatus(mutation: true);
        }
        return;
      }
      if (action == DeckPickerAction.emptyFilteredDeck) {
        final result = await collections.withCoreCollection(
          (backend, _) => _coreServices(backend).emptyFilteredDeck(deckId),
        );
        if (result.card || result.note || result.deck || result.studyQueues) {
          await _refreshCoreUndoStatus(mutation: true);
        }
        return;
      }
      // NOT_IMPLEMENTED: Core supports only the explicitly routed filtered
      // deck maintenance actions above. Add a Core service route before
      // exposing another action to users.
      throw UnsupportedError(
        'Deck action ${action.name} is not implemented for Core.',
      );
    }
    if (action == DeckPickerAction.rebuildFilteredDeck) {
      final id = deckId;
      final deck = _storage.decks.getDeck(id);
      if (deck == null) throw StateError('deck not found: $deckId');
      if (deck.kind case FilteredDeckKind(:final value)) {
        await _storage.buildFilteredDeck(
          deck_proto.FilteredDeckForUpdate(
            id: id,
            name: deck.name,
            config: value.deepCopy(),
            allowEmpty: true,
          ),
        );
        return;
      }
      throw StateError('filtered deck required: $deckId');
    }
    if (action == DeckPickerAction.emptyFilteredDeck) {
      await _storage.emptyFilteredDeck(deckId);
      return;
    }
    // NOT_IMPLEMENTED: add an explicit SQLite implementation before exposing
    // this action; never return a placeholder success.
    throw UnsupportedError(
      'Deck action ${action.name} is not implemented yet.',
    );
  }

  // Existing menu operations and captured reviewer operations share these
  // request builders and backend-specific execution helpers. The ordinary
  // public methods retain their default unguarded caller behavior.
  Future<T> _withActiveCustomStudy<T>(
    Future<T> Function(CoreCollectionServices?, CollectionSqliteStorage?) read,
  ) async => collections.coreOwnsCollection
      ? collections.withCoreCollection(
          (backend, _) => read(_coreServices(backend), null),
        )
      : read(null, _storage);

  @override
  Future<List<String>> customStudyTags(DeckPickerDeck deck) async =>
      (await customStudyTagOptions(deck)).tags;

  @override
  Future<CustomStudyTagOptions> customStudyTagOptions(DeckPickerDeck deck) =>
      _withActiveCustomStudy(
        (core, storage) => _customStudyTagOptionsUsing(deck, core, storage),
      );

  Future<CustomStudyTagOptions> _customStudyTagOptionsUsing(
    DeckPickerDeck deck,
    CoreCollectionServices? core,
    CollectionSqliteStorage? storage, {
    void Function()? requireCurrent,
  }) async {
    final id = _customStudyDeckId(deck);
    if (core != null) {
      if (deck.filtered) throw StateError('normal deck required: $id');
      final defaults = await core.customStudyDefaults(
        scheduler.CustomStudyDefaultsRequest(deckId: id),
      );
      requireCurrent?.call();
      final tags = defaults.tags.toList()
        ..sort((left, right) => left.name.compareTo(right.name));
      return CustomStudyTagOptions(
        tags: List.unmodifiable(tags.map((tag) => tag.name)),
        includedTags: List.unmodifiable(
          tags.where((tag) => tag.include).map((tag) => tag.name),
        ),
        excludedTags: List.unmodifiable(
          tags.where((tag) => tag.exclude).map((tag) => tag.name),
        ),
      );
    }
    final owner = storage!;
    final stored = owner.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    final allTags = owner.tags.allTags().map((tag) => tag.name);
    final selectedTags = await owner.tagsForDeck(id);
    requireCurrent?.call();
    final projection = projectTagsDialogInitialization(
      collectionTags: allTags,
      selectedNoteTags: [selectedTags],
      isCustomStudying: true,
    );
    projection.tags.sort();
    return CustomStudyTagOptions(tags: projection.tags.copyOfAllTagList());
  }

  scheduler.CustomStudyRequest _coreCustomStudyRequest(
    Int64 id,
    CustomStudyCommand command,
  ) {
    switch (command.mode) {
      case CustomStudyMode.tags:
        final request = command.tags!;
        final cramKind = switch (request.state.kind) {
          CustomStudyCramKind.CRAM_KIND_NEW =>
            scheduler.CustomStudyRequest_Cram_CramKind.CRAM_KIND_NEW,
          CustomStudyCramKind.CRAM_KIND_DUE =>
            scheduler.CustomStudyRequest_Cram_CramKind.CRAM_KIND_DUE,
          CustomStudyCramKind.CRAM_KIND_REVIEW =>
            scheduler.CustomStudyRequest_Cram_CramKind.CRAM_KIND_REVIEW,
          CustomStudyCramKind.CRAM_KIND_ALL =>
            scheduler.CustomStudyRequest_Cram_CramKind.CRAM_KIND_ALL,
        };
        return scheduler.CustomStudyRequest(
          deckId: id,
          cram: scheduler.CustomStudyRequest_Cram(
            kind: cramKind,
            cardLimit: request.cardLimit,
            tagsToInclude: request.includedTags,
            tagsToExclude: request.excludedTags,
          ),
        );
      case CustomStudyMode.reviewAhead:
        return scheduler.CustomStudyRequest(
          deckId: id,
          reviewAheadDays: command.value,
        );
      case CustomStudyMode.forgotten:
        return scheduler.CustomStudyRequest(
          deckId: id,
          forgotDays: command.value,
        );
      case CustomStudyMode.previewNewCards:
        return scheduler.CustomStudyRequest(
          deckId: id,
          previewDays: command.value,
        );
      case CustomStudyMode.extendNew:
        return scheduler.CustomStudyRequest(
          deckId: id,
          newLimitDelta: command.value,
        );
      case CustomStudyMode.extendReview:
        return scheduler.CustomStudyRequest(
          deckId: id,
          reviewLimitDelta: command.value,
        );
    }
  }

  void _validateCustomStudyCommand(CustomStudyCommand command) {
    switch (command.mode) {
      case CustomStudyMode.tags:
        final request = command.tags!;
        validateCustomStudyInput(
          cardLimit: request.cardLimit,
          includedTags: request.includedTags,
          excludedTags: request.excludedTags,
        );
      case CustomStudyMode.reviewAhead:
        validateReviewAheadDays(command.value);
      case CustomStudyMode.forgotten:
        validateForgottenCardsDays(command.value);
      case CustomStudyMode.previewNewCards:
        validatePreviewNewCardsDays(command.value);
      case CustomStudyMode.extendNew:
      case CustomStudyMode.extendReview:
        if (command.value < -0x80000000 || command.value > 0x7fffffff) {
          throw RangeError('limit delta must fit int32');
        }
    }
  }

  deck_proto.FilteredDeckForUpdate _sqliteCustomStudyRequest(
    String deckName,
    CustomStudyCommand command,
    Int64 existingSessionId, {
    String? newTagsName,
  }) {
    switch (command.mode) {
      case CustomStudyMode.tags:
        final request = command.tags!;
        final search = buildCustomStudySearch(
          deckName: deckName,
          state: request.state,
          includedTags: request.includedTags,
          excludedTags: request.excludedTags,
        );
        return deck_proto.FilteredDeckForUpdate(
          name:
              newTagsName ??
              'Custom Study Session ${DateTime.now().millisecondsSinceEpoch}',
          config: deck_proto.Deck_Filtered(reschedule: false)
            ..searchTerms.add(
              deck_proto.Deck_Filtered_SearchTerm(
                search: search,
                limit: request.cardLimit,
                order: deck_proto.Deck_Filtered_SearchTerm_Order.RANDOM,
              ),
            ),
          allowEmpty: false,
        );
      case CustomStudyMode.reviewAhead:
        return reviewAheadFilteredDeckRequest(
          existingSessionId: existingSessionId,
          deckName: deckName,
          days: command.value,
        );
      case CustomStudyMode.forgotten:
        return forgottenCardsFilteredDeckRequest(
          existingSessionId: existingSessionId,
          deckName: deckName,
          days: command.value,
        );
      case CustomStudyMode.previewNewCards:
        return previewNewCardsFilteredDeckRequest(
          existingSessionId: existingSessionId,
          deckName: deckName,
          days: command.value,
        );
      case CustomStudyMode.extendNew:
      case CustomStudyMode.extendReview:
        throw StateError('limit changes do not create a filtered deck');
    }
  }

  Future<FilteredDeckBuildResult?> _writeSqliteCustomStudy(
    CollectionSqliteStorage owner,
    Int64 id,
    String deckName,
    CustomStudyCommand command,
    Int64 existingSessionId, {
    String? newTagsName,
    CustomStudyMutationAdmission? admission,
  }) async {
    if (!command.createsFiltered) {
      await owner.extendCustomStudyLimits(
        id,
        newDelta: command.mode == CustomStudyMode.extendNew ? command.value : 0,
        reviewDelta: command.mode == CustomStudyMode.extendReview
            ? command.value
            : 0,
        admission: admission,
      );
      return null;
    }
    return owner.buildFilteredDeck(
      _sqliteCustomStudyRequest(
        deckName,
        command,
        existingSessionId,
        newTagsName: newTagsName,
      ),
      admission: admission,
    );
  }

  Future<void> _writeActiveCustomStudy(
    DeckPickerDeck deck,
    CustomStudyCommand command,
  ) async {
    _validateCustomStudyCommand(command);
    final id = _customStudyDeckId(deck);
    if (collections.coreOwnsCollection) {
      if (deck.filtered && command.createsFiltered) {
        throw StateError('normal deck required: $id');
      }
      await collections.withCoreCollection(
        (backend, _) =>
            _coreServices(backend)
                .customStudy(_coreCustomStudyRequest(id, command)),
      );
      return;
    }
    final owner = _storage;
    if (!command.createsFiltered) {
      // Preserve the existing storage validation and zero-delta behavior.
      await _writeSqliteCustomStudy(owner, id, deck.name, command, Int64.ZERO);
      return;
    }
    final stored = owner.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    final existingId = command.mode == CustomStudyMode.tags
        ? Int64.ZERO
        : owner.decks.getDeckId('Custom Study Session') ?? Int64.ZERO;
    final existing = existingId == Int64.ZERO
        ? null
        : owner.decks.getDeck(existingId);
    if (existing != null && existing.kind is! FilteredDeckKind) {
      throw StateError('custom study deck already exists as a normal deck');
    }
    await _writeSqliteCustomStudy(owner, id, stored.name, command, existingId);
  }

  @override
  Future<void> createCustomStudy(
    DeckPickerDeck deck,
    CustomStudyTagsRequest request,
  ) => _writeActiveCustomStudy(deck, CustomStudyCommand.tags(request));

  Future<bool> _customStudyAvailabilityUsing(
    DeckPickerDeck deck,
    int days,
    CustomStudyMode mode,
    CoreCollectionServices? core,
    CollectionSqliteStorage? storage, {
    void Function()? requireCurrent,
  }) async {
    final reviewAhead = mode == CustomStudyMode.reviewAhead;
    if (reviewAhead) {
      validateReviewAheadDays(days);
    } else {
      validateForgottenCardsDays(days);
    }
    final id = _customStudyDeckId(deck);
    if (core != null) {
      if (deck.filtered) throw StateError('normal deck required: $id');
      final search = reviewAhead
          ? buildReviewAheadAvailabilitySearch(deckName: deck.name, days: days)
          : buildForgottenCardsAvailabilitySearch(
              deckName: deck.name,
              days: days,
            );
      final found = await core.searchCards(search);
      requireCurrent?.call();
      return found.ids.isNotEmpty;
    }
    final owner = storage!;
    final stored = owner.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    final search = reviewAhead
        ? buildReviewAheadAvailabilitySearch(deckName: stored.name, days: days)
        : buildForgottenCardsAvailabilitySearch(
            deckName: stored.name,
            days: days,
          );
    final found = await owner.hasCardsMatchingSearch(search);
    requireCurrent?.call();
    return found;
  }

  @override
  Future<bool> hasReviewAheadCards(DeckPickerDeck deck, int days) =>
      _withActiveCustomStudy(
        (core, storage) => _customStudyAvailabilityUsing(
          deck,
          days,
          CustomStudyMode.reviewAhead,
          core,
          storage,
        ),
      );

  @override
  Future<void> createReviewAhead(DeckPickerDeck deck, int days) =>
      _writeActiveCustomStudy(
        deck,
        CustomStudyCommand.days(CustomStudyMode.reviewAhead, days),
      );

  @override
  Future<bool> hasForgottenCards(DeckPickerDeck deck, int days) =>
      _withActiveCustomStudy(
        (core, storage) => _customStudyAvailabilityUsing(
          deck,
          days,
          CustomStudyMode.forgotten,
          core,
          storage,
        ),
      );

  @override
  Future<void> createForgottenCards(DeckPickerDeck deck, int days) =>
      _writeActiveCustomStudy(
        deck,
        CustomStudyCommand.days(CustomStudyMode.forgotten, days),
      );

  @override
  Future<void> createPreviewNewCards(DeckPickerDeck deck, int days) =>
      _writeActiveCustomStudy(
        deck,
        CustomStudyCommand.days(CustomStudyMode.previewNewCards, days),
      );

  @override
  Future<DeckDescription> loadDescription(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      final stored = await collections.withCoreCollection(
        (backend, _) => _coreServices(backend).getDeck(id),
      );
      if (!stored.hasNormal()) throw StateError('normal deck required: $id');
      return DeckDescription(
        description: stored.normal.description,
        markdown: stored.normal.markdownDescription,
      );
    }
    final stored = _storage.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    final normal = (stored.kind as NormalDeckKind).value;
    return DeckDescription(
      description: normal.description,
      markdown: normal.markdownDescription,
    );
  }

  @override
  Future<void> saveDescription(
    DeckPickerDeck deck, {
    required String description,
    required bool markdownDescription,
  }) async {
    final id = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final stored = await services.getDeck(id);
        if (!stored.hasNormal()) throw StateError('normal deck required: $id');
        stored.normal
          ..description = description
          ..markdownDescription = markdownDescription;
        await services.updateDeck(stored);
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.updateDeckDescription(
      id,
      description: description,
      markdownDescription: markdownDescription,
    );
  }

  @override
  Future<CustomStudyLimitDefaults> customStudyLimitDefaults(
    DeckPickerDeck deck,
  ) => _withActiveCustomStudy(
    (core, storage) => _customStudyLimitDefaultsUsing(deck, core, storage),
  );

  Future<CustomStudyLimitDefaults> _customStudyLimitDefaultsUsing(
    DeckPickerDeck deck,
    CoreCollectionServices? core,
    CollectionSqliteStorage? storage, {
    void Function()? requireCurrent,
  }) async {
    final id = _customStudyDeckId(deck);
    if (core != null) {
      final defaults = await core.customStudyDefaults(
        scheduler.CustomStudyDefaultsRequest(deckId: id),
      );
      requireCurrent?.call();
      return CustomStudyLimitDefaults(
        extendNew: defaults.extendNew,
        extendReview: defaults.extendReview,
        availableNew: defaults.availableNew,
        availableReview: defaults.availableReview,
        availableNewInChildren: defaults.availableNewInChildren,
        availableReviewInChildren: defaults.availableReviewInChildren,
      );
    }
    final defaults = await storage!.customStudyLimitDefaults(id);
    requireCurrent?.call();
    return CustomStudyLimitDefaults(
      extendNew: defaults.extendNew,
      extendReview: defaults.extendReview,
      availableNew: defaults.availableNew,
      availableReview: defaults.availableReview,
      availableNewInChildren: defaults.availableNewInChildren,
      availableReviewInChildren: defaults.availableReviewInChildren,
    );
  }

  @override
  Future<void> extendTodayLimits(
    DeckPickerDeck deck,
    CustomStudyLimitRequest request,
  ) => _writeActiveCustomStudy(deck, CustomStudyCommand.limits(request));

  @override
  DeckPresetAssociationSource capturePresetAssociation(
    DeckPickerDeck deck, {
    required String? visibleProfileId,
  }) {
    final id = deck.exactId ?? Int64(deck.id);
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final core = collections.coreOwnsCollection;
    final storage = collections.storage;
    final backend = collections.coreBackend;
    final epoch = collections.sqliteViewEpoch;

    bool current() =>
        visibleProfileId != null &&
        visibleProfileId.isNotEmpty &&
        profile != null &&
        profile.value == visibleProfileId &&
        !deck.filtered &&
        collections.isInitialized &&
        collections.openProfileId == profile &&
        collections.isOpenFor(profile) &&
        collections.coreOwnsCollection == core &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        (core
            ? backend != null && identical(collections.coreBackend, backend)
            : storage != null &&
                  identical(collections.storage, storage) &&
                  collections.sqliteViewReady &&
                  !collections.sqliteViewTransitionPending &&
                  identical(collections.sqliteViewEpoch, epoch));

    void requireCurrent() {
      if (!current()) throw StateError('Preset association collection changed');
    }

    DeckPresetAssociation result(
      Int64 presetId,
      String name,
      List<({Int64 id, String name})> members,
    ) {
      requireCurrent();
      members.sort((left, right) {
        final byName = left.name.compareTo(right.name);
        return byName == 0 ? left.id.compareTo(right.id) : byName;
      });
      if (members.where((member) => member.id == id).length != 1 ||
          members.map((member) => member.id).toSet().length != members.length) {
        throw StateError('Invalid preset association membership');
      }
      return DeckPresetAssociation(
        presetId: presetId,
        presetName: name,
        selectedDeckId: id,
        decks: members,
      );
    }

    Future<DeckPresetAssociation> load() async {
      requireCurrent();
      if (core) {
        throw UnsupportedError('Preset membership unavailable for Anki Core');
      }
      final snapshot = await collections.withCapturedSqliteCollection(
        profile!,
        storage!,
        (owner) async {
          requireCurrent();
          final selected = owner.decks.getDeck(id);
          final configId = selected?.configId;
          if (configId == null) throw StateError('Normal deck required');
          final config = owner.deckConfigs.getDeckConfig(configId);
          if (config == null) throw StateError('Preset not found');
          return result(configId, config.name, [
            for (final candidate in owner.decks.getAllDecksInNameOrder())
              if (candidate.configId == configId)
                (
                  id: candidate.id,
                  name: candidate.name.replaceAll('\x1f', '::'),
                ),
          ]);
        },
      );
      requireCurrent();
      return snapshot;
    }

    return DeckPresetAssociationSource(
      isCurrent: current,
      load: load,
      available: !core,
      changes: core
          ? const Stream<Object>.empty()
          : collections.sqliteViewChanges,
    );
  }

  @override
  Future<DeckOptionsValues> loadDeckOptions(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    late final DeckConfig config;
    late final deck_proto.Deck_Normal normal;
    late final int today;
    late final bool fsrsEnabled;
    late final bool newCardsIgnoreReviewLimit;
    late final bool applyAllParentLimits;
    late final String cardStateCustomizer;
    late final bool fsrsLegacyEvaluateEnabled;
    deck_config_proto.DeckConfigsForUpdate_CurrentDeck_Limits? coreLimits;
    if (collections.coreOwnsCollection) {
      _coreDeckOptionsDeckId = id;
      final values = await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final stored = await services.getDeck(id);
        if (!stored.hasNormal()) throw StateError('normal deck required: $id');
        final coreConfigId = stored.normal.configId;
        final response = await services.getDeckConfig(coreConfigId);
        final configForUpdate = await services.getDeckConfigsForUpdate(id);
        final timing = await services.schedulerTimingToday();
        return (
          DeckConfig.fromProto(response),
          stored.normal,
          timing.daysElapsed,
          configForUpdate.fsrs,
          configForUpdate.newCardsIgnoreReviewLimit,
          configForUpdate.applyAllParentLimits,
          configForUpdate.cardStateCustomizer,
          configForUpdate.fsrsLegacyEvaluate,
          configForUpdate.fsrsHealthCheck,
          configForUpdate.currentDeck.limits,
        );
      });
      config = values.$1;
      normal = values.$2;
      today = values.$3;
      _coreCurrentCollectionDay = today;
      fsrsEnabled = values.$4;
      newCardsIgnoreReviewLimit = values.$5;
      applyAllParentLimits = values.$6;
      cardStateCustomizer = values.$7;
      fsrsLegacyEvaluateEnabled = values.$8;
      _coreFsrsHealthCheck = values.$9;
      coreLimits = values.$10;
    } else {
      final stored = _storage.decks.getDeck(id);
      if (stored == null) throw StateError('deck not found: $id');
      final sqliteConfigId = stored.configId;
      if (sqliteConfigId == null) throw StateError('normal deck required: $id');
      final sqliteConfig = _storage.deckConfigs.getDeckConfig(sqliteConfigId);
      if (sqliteConfig == null) {
        throw StateError('missing deck configuration: $sqliteConfigId');
      }
      config = sqliteConfig;
      normal = (stored.kind as NormalDeckKind).value;
      today = currentCollectionDay;
      fsrsEnabled = _storage.readCollectionConfig('fsrs') == true;
      newCardsIgnoreReviewLimit =
          _storage.readCollectionConfig('newCardsIgnoreReviewLimit') == true;
      applyAllParentLimits =
          _storage.readCollectionConfig('applyAllParentLimits') == true;
      cardStateCustomizer = _storage.readCardStateCustomizer();
      fsrsLegacyEvaluateEnabled =
          _storage.readCollectionConfig('fsrsLegacyEvaluate') == true;
    }
    int? activeTodayLimit(
      bool present,
      deck_proto.Deck_Normal_DayLimit limit,
    ) => present && limit.hasLimit() && limit.hasToday() && limit.today == today
        ? limit.limit
        : null;
    final defaults = DeckConfig.defaults().inner;
    final storedEasyDaysPercentages = config.inner.easyDaysPercentages;
    final easyDaysPercentages =
        storedEasyDaysPercentages.length == 7 &&
            storedEasyDaysPercentages.every(
              (percentage) =>
                  percentage.isFinite && percentage >= 0 && percentage <= 1,
            )
        ? storedEasyDaysPercentages
        : defaults.easyDaysPercentages;
    final insertionOrderUnknown = config.inner.unknownFields
        .getField(20)
        ?.varints;
    final newCardInsertOrder = config.inner.hasNewCardInsertOrder()
        ? config.inner.newCardInsertOrder.value
        : insertionOrderUnknown != null && insertionOrderUnknown.isNotEmpty
        ? insertionOrderUnknown.last.toInt()
        : defaults.newCardInsertOrder.value;
    int rawEnumValue(int tag, bool present, int value, int defaultValue) {
      if (present) return value;
      final unknown = config.inner.unknownFields.getField(tag)?.varints;
      return unknown != null && unknown.isNotEmpty
          ? unknown.last.toInt()
          : defaultValue;
    }

    final escapedPresetName = config.name
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"');
    return DeckOptionsValues(
      presetId: config.id,
      newPerDay: config.inner.newPerDay,
      reviewsPerDay: config.inner.reviewsPerDay,
      newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
      applyAllParentLimits: applyAllParentLimits,
      deckDailyLimitOverrides: DeckDailyLimitOverrides(
        newLimit: normal.hasNewLimit() ? normal.newLimit : null,
        reviewLimit: normal.hasReviewLimit() ? normal.reviewLimit : null,
        newLimitToday: coreLimits == null
            ? activeTodayLimit(normal.hasNewLimitToday(), normal.newLimitToday)
            : coreLimits.newTodayActive
            ? coreLimits.newToday
            : null,
        reviewLimitToday: coreLimits == null
            ? activeTodayLimit(
                normal.hasReviewLimitToday(),
                normal.reviewLimitToday,
              )
            : coreLimits.reviewTodayActive
            ? coreLimits.reviewToday
            : null,
        collectionDay: today,
      ),
      fsrsParameters: config.fsrsParams,
      fsrsParamSearch: config.inner.paramSearch,
      ignoreRevlogsBeforeDate: config.inner.ignoreRevlogsBeforeDate,
      cardStateCustomizer: cardStateCustomizer,
      fsrsParamSearchPlaceholder: 'preset:"$escapedPresetName" -is:suspended',
      fsrsLegacyEvaluateEnabled: fsrsLegacyEvaluateEnabled,
      autoAdvance: DeckAutoAdvanceOptions(
        questionAction: QuestionAction.fromCode(
          config.inner.hasQuestionAction()
              ? config.inner.questionAction.value
              : DeckConfig.defaults().inner.questionAction.value,
        ),
        answerAction: AnswerAction.fromCode(
          config.inner.hasAnswerAction()
              ? config.inner.answerAction.value
              : DeckConfig.defaults().inner.answerAction.value,
        ),
        secondsToShowQuestion: config.inner.hasSecondsToShowQuestion()
            ? config.inner.secondsToShowQuestion
            : DeckConfig.defaults().inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.hasSecondsToShowAnswer()
            ? config.inner.secondsToShowAnswer
            : DeckConfig.defaults().inner.secondsToShowAnswer,
        waitForAudio: config.inner.hasWaitForAudio()
            ? config.inner.waitForAudio
            : DeckConfig.defaults().inner.waitForAudio,
      ),
      desiredRetention: config.inner.desiredRetention,
      historicalRetention: config.inner.historicalRetention,
      defaultHistoricalRetention: defaults.historicalRetention,
      easyDaysPercentages: List<double>.of(easyDaysPercentages),
      fsrsEnabled: fsrsEnabled,
      learnSteps: List<double>.of(config.inner.learnSteps),
      newCardInsertOrder: newCardInsertOrder,
      newCardGatherPriority: rawEnumValue(
        34,
        config.inner.hasNewCardGatherPriority(),
        config.inner.newCardGatherPriority.value,
        defaults.newCardGatherPriority.value,
      ),
      newCardSortOrder: rawEnumValue(
        32,
        config.inner.hasNewCardSortOrder(),
        config.inner.newCardSortOrder.value,
        defaults.newCardSortOrder.value,
      ),
      newMix: rawEnumValue(
        30,
        config.inner.hasNewMix(),
        config.inner.newMix.value,
        defaults.newMix.value,
      ),
      interdayLearningMix: rawEnumValue(
        31,
        config.inner.hasInterdayLearningMix(),
        config.inner.interdayLearningMix.value,
        defaults.interdayLearningMix.value,
      ),
      reviewOrder: rawEnumValue(
        33,
        config.inner.hasReviewOrder(),
        config.inner.reviewOrder.value,
        defaults.reviewOrder.value,
      ),
      defaultNewCardGatherPriority: defaults.newCardGatherPriority.value,
      defaultNewCardSortOrder: defaults.newCardSortOrder.value,
      defaultNewMix: defaults.newMix.value,
      defaultInterdayLearningMix: defaults.interdayLearningMix.value,
      defaultReviewOrder: defaults.reviewOrder.value,
      maximumReviewInterval: config.inner.hasMaximumReviewInterval()
          ? config.inner.maximumReviewInterval
          : defaults.maximumReviewInterval,
      defaultMaximumReviewInterval: defaults.maximumReviewInterval,
      initialEase: config.inner.hasInitialEase()
          ? config.inner.initialEase
          : defaults.initialEase,
      defaultInitialEase: defaults.initialEase,
      easyMultiplier: config.inner.hasEasyMultiplier()
          ? config.inner.easyMultiplier
          : defaults.easyMultiplier,
      defaultEasyMultiplier: defaults.easyMultiplier,
      intervalMultiplier: config.inner.hasIntervalMultiplier()
          ? config.inner.intervalMultiplier
          : defaults.intervalMultiplier,
      defaultIntervalMultiplier: defaults.intervalMultiplier,
      hardMultiplier: config.inner.hasHardMultiplier()
          ? config.inner.hardMultiplier
          : defaults.hardMultiplier,
      defaultHardMultiplier: defaults.hardMultiplier,
      lapseMultiplier: config.inner.hasLapseMultiplier()
          ? config.inner.lapseMultiplier
          : defaults.lapseMultiplier,
      defaultLapseMultiplier: defaults.lapseMultiplier,
      defaultLearnSteps: List<double>.of(defaults.learnSteps),
      graduatingIntervalGood: config.inner.hasGraduatingIntervalGood()
          ? config.inner.graduatingIntervalGood.toDouble()
          : defaults.graduatingIntervalGood.toDouble(),
      graduatingIntervalEasy: config.inner.hasGraduatingIntervalEasy()
          ? config.inner.graduatingIntervalEasy.toDouble()
          : defaults.graduatingIntervalEasy.toDouble(),
      defaultGraduatingIntervalGood: defaults.graduatingIntervalGood,
      defaultGraduatingIntervalEasy: defaults.graduatingIntervalEasy,
      buryNew: config.inner.hasBuryNew()
          ? config.inner.buryNew
          : defaults.buryNew,
      buryReviews: config.inner.hasBuryReviews()
          ? config.inner.buryReviews
          : defaults.buryReviews,
      buryInterdayLearning: config.inner.hasBuryInterdayLearning()
          ? config.inner.buryInterdayLearning
          : defaults.buryInterdayLearning,
      disableAutoplay: config.inner.hasDisableAutoplay()
          ? config.inner.disableAutoplay
          : defaults.disableAutoplay,
      skipQuestionWhenReplayingAnswer:
          config.inner.hasSkipQuestionWhenReplayingAnswer()
          ? config.inner.skipQuestionWhenReplayingAnswer
          : defaults.skipQuestionWhenReplayingAnswer,
      defaultDisableAutoplay: defaults.disableAutoplay,
      defaultSkipQuestionWhenReplayingAnswer:
          defaults.skipQuestionWhenReplayingAnswer,
      capAnswerTimeToSecs: config.inner.hasCapAnswerTimeToSecs()
          ? config.inner.capAnswerTimeToSecs
          : defaults.capAnswerTimeToSecs,
      showTimer: config.inner.showTimer,
      stopTimerOnAnswer: config.inner.stopTimerOnAnswer,
      defaultCapAnswerTimeToSecs: defaults.capAnswerTimeToSecs,
      defaultShowTimer: defaults.showTimer,
      defaultStopTimerOnAnswer: defaults.stopTimerOnAnswer,
      defaultBuryNew: defaults.buryNew,
      defaultBuryReviews: defaults.buryReviews,
      defaultBuryInterdayLearning: defaults.buryInterdayLearning,
      relearnSteps: List<double>.of(config.inner.relearnSteps),
      defaultRelearnSteps: List<double>.of(defaults.relearnSteps),
      minimumLapseInterval: config.inner.hasMinimumLapseInterval()
          ? config.inner.minimumLapseInterval
          : defaults.minimumLapseInterval,
      defaultMinimumLapseInterval: defaults.minimumLapseInterval,
      leechThreshold: config.inner.hasLeechThreshold()
          ? config.inner.leechThreshold
          : defaults.leechThreshold,
      defaultLeechThreshold: defaults.leechThreshold,
      leechAction: config.inner.hasLeechAction()
          ? config.inner.leechAction
          : defaults.leechAction,
      defaultLeechAction: defaults.leechAction,
      deckDesiredRetention: normal.hasDesiredRetention()
          ? normal.desiredRetention
          : null,
      fsrsSimulatorRequest: SimulateFsrsReviewRequest(
        params: config.fsrsParams,
        desiredRetention: normal.hasDesiredRetention()
            ? normal.desiredRetention
            : config.inner.desiredRetention,
        deckSize: 0,
        daysToSimulate: 365,
        newLimit: config.inner.newPerDay,
        reviewLimit: config.inner.reviewsPerDay,
        maxInterval: config.inner.maximumReviewInterval,
        search: 'preset:"$escapedPresetName" -is:suspended',
        newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
        easyDaysPercentages: easyDaysPercentages,
        reviewOrder: config.inner.reviewOrder,
        suspendAfterLapseCount: config.inner.leechAction.value == 0
            ? config.inner.leechThreshold
            : null,
        historicalRetention: config.inner.historicalRetention,
        learningStepCount: config.inner.learnSteps.length,
        relearningStepCount: config.inner.relearnSteps.length,
      ),
    );
  }

  @override
  Future<IgnoredBeforeCount> getIgnoredBeforeCount(
    DeckPickerDeck deck,
    String date,
    String search,
  ) async {
    if (collections.coreOwnsCollection) {
      final response = await collections.withCoreCollection(
        (backend, _) => _coreServices(backend).getIgnoredBeforeCount(
          deck_config_proto.GetIgnoredBeforeCountRequest(
            ignoreRevlogsBeforeDate: date,
            search: search,
          ),
        ),
      );
      return IgnoredBeforeCount(
        included: BigInt.from(response.included.toInt()),
        total: BigInt.from(response.total.toInt()),
      );
    }
    final result = await _storage.ignoredBeforeCardCountForDeck(
      deck.exactId ?? Int64(deck.id),
      date,
      search: search,
    );
    return IgnoredBeforeCount(included: result.$1, total: result.$2);
  }

  @override
  Future<FsrsLegacyCollectionEvaluationResult>
  evaluateFsrsParametersLegacyForDeck(
    DeckPickerDeck deck, {
    required String search,
    required List<double> parameters,
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) async {
    final id = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      if (deck.filtered) {
        throw StateError('legacy FSRS evaluation requires a normal deck');
      }
      if (shouldAbort()) throw StateError('FSRS evaluation was cancelled.');
      final result = await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final stored = await services.getDeck(id);
        if (!stored.hasNormal()) {
          throw StateError('legacy FSRS evaluation requires a normal deck');
        }
        final config = await services.getDeckConfig(stored.normal.configId);
        final query = search.trim().isEmpty
            ? 'preset:"${config.name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}" -is:suspended'
            : search;
        final ignoreBefore = config.hasConfig()
            ? config.config.ignoreRevlogsBeforeDate
            : '';
        final ignoreBeforeMs = _fsrsIgnoreRevlogsBefore(ignoreBefore);
        final metrics = await services.evaluateFsrsParametersLegacy(
          scheduler.EvaluateParamsLegacyRequest(
            params: checkAndFillFsrsSimulationParameters(parameters),
            search: query,
            ignoreRevlogsBeforeMs: ignoreBeforeMs,
          ),
        );
        final count = await services.getIgnoredBeforeCount(
          deck_config_proto.GetIgnoredBeforeCountRequest(
            ignoreRevlogsBeforeDate: ignoreBefore,
            search: query,
          ),
        );
        return (metrics, count.total.toInt());
      });
      if (shouldAbort()) throw StateError('FSRS evaluation was cancelled.');
      onProgress(
        FsrsTrainingProgress(
          splits: [
            FsrsTrainingSplitProgress(
              epoch: 1,
              epochTotal: 1,
              itemsProcessed: result.$2,
              itemsTotal: result.$2,
            ),
          ],
          finished: true,
          reviews: result.$2,
        ),
      );
      return FsrsLegacyCollectionEvaluationResult(
        metrics: FsrsLegacyEvaluationMetrics(
          logLoss: result.$1.logLoss,
          rmseBins: result.$1.rmseBins,
        ),
        reviewCount: result.$2,
      );
    }
    final stored = _storage.decks.getDeck(id);
    if (deck.filtered || stored == null || stored.kind is! NormalDeckKind) {
      throw StateError('legacy FSRS evaluation requires a normal deck');
    }
    final configId = stored.configId;
    if (configId == null) throw StateError('normal deck requires a preset');
    final config = _storage.deckConfigs.getDeckConfig(configId);
    if (config == null) {
      throw StateError('missing deck configuration: $configId');
    }
    final query = search.trim().isEmpty
        ? 'preset:"${config.name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}" -is:suspended'
        : search;
    final ignoreBefore = _fsrsIgnoreRevlogsBefore(
      config.inner.ignoreRevlogsBeforeDate,
    );
    return _storage.evaluateFsrsParametersLegacy(
      search: query,
      ignoreRevlogsBefore: ignoreBefore,
      parameters: checkAndFillFsrsSimulationParameters(parameters),
      onProgress: (progress) {
        if (shouldAbort()) return false;
        onProgress(progress);
        return !shouldAbort();
      },
    );
  }

  @override
  Future<SimulateFsrsReviewResponse> simulateFsrsReviewForDeck(
    DeckPickerDeck deck,
    SimulateFsrsReviewRequest request,
  ) {
    if (deck.filtered) {
      throw StateError('FSRS simulation requires a normal deck.');
    }
    if (collections.coreOwnsCollection) {
      return collections.withCoreCollection(
        (backend, _) => _coreServices(backend).simulateFsrsReview(request),
      );
    }
    return _storage.simulateFsrsReview(request);
  }

  @override
  Future<SimulateFsrsWorkloadResponse> simulateFsrsWorkloadForDeck(
    DeckPickerDeck deck,
    SimulateFsrsReviewRequest request,
  ) {
    if (deck.filtered) {
      throw StateError('FSRS simulation requires a normal deck.');
    }
    if (collections.coreOwnsCollection) {
      return collections.withCoreCollection(
        (backend, _) => _coreServices(backend).simulateFsrsWorkload(request),
      );
    }
    return _storage.simulateFsrsWorkload(request);
  }

  @override
  Future<double> computeOptimalRetentionForDeck(
    DeckPickerDeck deck,
    SimulateFsrsReviewRequest request, {
    required bool Function(FsrsComputeRetentionProgress progress) onProgress,
    bool Function()? shouldAbort,
  }) {
    if (deck.filtered) {
      throw StateError('FSRS retention computation requires a normal deck.');
    }
    if (collections.coreOwnsCollection) {
      return collections.withCoreCollection((backend, _) async {
        if (shouldAbort?.call() == true) {
          throw StateError('FSRS retention computation was cancelled.');
        }
        final result = await _coreServices(backend)
            .computeOptimalRetention(request);
        if (shouldAbort?.call() == true) {
          throw StateError('FSRS retention computation was cancelled.');
        }
        return result.optimalRetention;
      });
    }
    return _storage.computeOptimalRetention(
      request,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
    );
  }

  @override
  bool canOptimizeFsrsParameters(DeckPickerDeck deck) {
    if (deck.filtered || deck.exactId == null) return false;
    if (collections.coreOwnsCollection) return true;
    final storage = _storage;
    final stored = storage.decks.getDeck(deck.exactId!);
    final configId = stored?.configId;
    return stored?.kind is NormalDeckKind &&
        configId != null &&
        storage.deckConfigs.getDeckConfig(configId) != null;
  }

  @override
  bool canComputeCurrentPresetFsrsParameters(DeckPickerDeck deck) {
    if (deck.filtered || deck.exactId == null) return false;
    if (collections.coreOwnsCollection) return true;
    final storage = _storage;
    final stored = storage.decks.getDeck(deck.exactId!);
    final configId = stored?.configId;
    return stored?.kind is NormalDeckKind &&
        configId != null &&
        storage.deckConfigs.getDeckConfig(configId) != null;
  }

  @override
  bool get currentPresetFsrsHealthCheckEnabled => fsrsHealthCheckEnabled;

  @override
  bool get fsrsHealthCheckEnabled => collections.coreOwnsCollection
      ? (_coreFsrsHealthCheck ?? true)
      : _storage.readCollectionConfig('fsrsHealthCheck') != false;

  @override
  Future<void> saveFsrsHealthCheckEnabled(bool enabled) async {
    if (collections.coreOwnsCollection) {
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final deckId =
            _coreDeckOptionsDeckId ??
            _coreCurrentStudyDeckId ??
            (await services.getCurrentDeck()).id;
        final state = await services.getDeckConfigsForUpdate(deckId);
        final storedDeck = await services.getDeck(deckId);
        if (!storedDeck.hasNormal()) {
          throw StateError('FSRS health check requires a normal deck');
        }
        final config = await services.getDeckConfig(storedDeck.normal.configId);
        await services.updateDeckConfigs(
          deck_config_proto.UpdateDeckConfigsRequest(
            targetDeckId: deckId,
            configs: [config],
            mode: deck_config_proto
                .UpdateDeckConfigsMode
                .UPDATE_DECK_CONFIGS_MODE_NORMAL,
            cardStateCustomizer: state.cardStateCustomizer,
            fsrs: state.fsrs,
            fsrsHealthCheck: enabled,
            applyAllParentLimits: state.applyAllParentLimits,
            newCardsIgnoreReviewLimit: state.newCardsIgnoreReviewLimit,
            limits: state.currentDeck.limits,
          ),
        );
      });
      _coreFsrsHealthCheck = enabled;
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.writeCollectionConfig('fsrsHealthCheck', enabled);
  }

  @override
  Future<FsrsCurrentPresetParametersResult>
  computeCurrentPresetFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) {
    if (!canComputeCurrentPresetFsrsParameters(deck)) {
      throw StateError(
        'Current-preset FSRS computation is unavailable for this deck.',
      );
    }
    if (collections.coreOwnsCollection) {
      return collections.withCoreCollection((backend, _) async {
        if (shouldAbort()) throw StateError('FSRS computation was cancelled.');
        final services = _coreServices(backend);
        final stored = await services.getDeck(deck.exactId!);
        if (!stored.hasNormal()) {
          throw StateError(
            'Current-preset FSRS computation requires a normal deck.',
          );
        }
        final config = await services.getDeckConfig(stored.normal.configId);
        final inner = config.hasConfig()
            ? config.config
            : deck_config_proto.DeckConfig_Config();
        final search =
            'preset:"${config.name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}" -is:suspended';
        final response = await services.computeFsrsParameters(
          scheduler.ComputeFsrsParamsRequest(
            search: search,
            currentParams: DeckConfig.fromProto(config).fsrsParams,
            ignoreRevlogsBeforeMs: _fsrsIgnoreRevlogsBefore(
              inner.ignoreRevlogsBeforeDate,
            ),
            numOfRelearningSteps: inner.relearnSteps.length,
            healthCheck: currentPresetFsrsHealthCheckEnabled,
          ),
        );
        if (shouldAbort()) throw StateError('FSRS computation was cancelled.');
        final reviewCount = (await services.getIgnoredBeforeCount(
          deck_config_proto.GetIgnoredBeforeCountRequest(
            ignoreRevlogsBeforeDate: inner.ignoreRevlogsBeforeDate,
            search: search,
          ),
        )).total.toInt();
        final progress = FsrsTrainingProgress(
          splits: [
            FsrsTrainingSplitProgress(
              epoch: 1,
              epochTotal: 1,
              itemsProcessed: response.fsrsItems,
              itemsTotal: response.fsrsItems,
            ),
          ],
          finished: true,
          reviews: reviewCount,
        );
        onProgress(progress);
        return FsrsCurrentPresetParametersResult(
          parameters: response.params,
          fsrsItems: response.fsrsItems,
          healthCheckPassed: response.hasHealthCheckPassed()
              ? response.healthCheckPassed
              : null,
          progress: progress,
        );
      });
    }
    return _storage.computeCurrentPresetFsrsParametersForDeck(
      deck.exactId!,
      healthCheck: currentPresetFsrsHealthCheckEnabled,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
    );
  }

  @override
  Future<void> optimizeFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) async {
    if (!canOptimizeFsrsParameters(deck)) {
      throw StateError('FSRS optimization is unavailable for this deck.');
    }
    if (collections.coreOwnsCollection) {
      final result = await computeCurrentPresetFsrsParametersForDeck(
        deck,
        onProgress: onProgress,
        shouldAbort: shouldAbort,
      );
      if (shouldAbort()) throw StateError('FSRS optimization was cancelled.');
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final stored = await services.getDeck(deck.exactId!);
        final config = await services.getDeckConfig(stored.normal.configId);
        if (!config.hasConfig()) {
          config.config = deck_config_proto.DeckConfig_Config();
        }
        config.config.fsrsParams4.clear();
        config.config.fsrsParams5.clear();
        config.config.fsrsParams6
          ..clear()
          ..addAll(result.parameters);
        final state = await services.getDeckConfigsForUpdate(deck.exactId!);
        await services.updateDeckConfigs(
          deck_config_proto.UpdateDeckConfigsRequest(
            targetDeckId: deck.exactId!,
            configs: [config],
            mode: deck_config_proto
                .UpdateDeckConfigsMode
                .UPDATE_DECK_CONFIGS_MODE_NORMAL,
            cardStateCustomizer: state.cardStateCustomizer,
            fsrs: state.fsrs,
            fsrsHealthCheck: state.fsrsHealthCheck,
            newCardsIgnoreReviewLimit: state.newCardsIgnoreReviewLimit,
            applyAllParentLimits: state.applyAllParentLimits,
            limits: state.currentDeck.limits,
          ),
        );
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.optimizeFsrsParametersForDeck(
      deck.exactId!,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
    );
  }

  @override
  Future<void> saveDeckOptionsAndOptimizeFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required int newPerDay,
    required int reviewsPerDay,
    required DeckAutoAdvanceOptions autoAdvance,
    List<double>? fsrsParameters,
    String? fsrsParamSearch,
    String? ignoreRevlogsBeforeDate,
    String? cardStateCustomizer,
    double? desiredRetention,
    double? historicalRetention,
    bool updateDeckDesiredRetention = false,
    double? deckDesiredRetention,
    bool fsrsReschedule = false,
    bool? fsrsEnabled,
    List<double>? easyDaysPercentages,
    List<double>? learnSteps,
    int? newCardInsertOrder,
    int? newCardGatherPriority,
    int? newCardSortOrder,
    int? newMix,
    int? interdayLearningMix,
    int? reviewOrder,
    int? graduatingIntervalGood,
    int? graduatingIntervalEasy,
    int? maximumReviewInterval,
    double? initialEase,
    double? easyMultiplier,
    double? intervalMultiplier,
    double? hardMultiplier,
    double? lapseMultiplier,
    bool? buryNew,
    bool? buryReviews,
    bool? buryInterdayLearning,
    bool? newCardsIgnoreReviewLimit,
    bool? applyAllParentLimits,
    bool? disableAutoplay,
    bool? skipQuestionWhenReplayingAnswer,
    List<double>? relearnSteps,
    int? minimumLapseInterval,
    int? leechThreshold,
    DeckConfig_Config_LeechAction? leechAction,
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) async {
    if (!canOptimizeFsrsParameters(deck)) {
      throw StateError('FSRS optimization is unavailable for this deck.');
    }
    if (collections.coreOwnsCollection) {
      await saveDeckOptions(
        deck,
        newPerDay: newPerDay,
        reviewsPerDay: reviewsPerDay,
        autoAdvance: autoAdvance,
        fsrsParameters: fsrsParameters,
        fsrsParamSearch: fsrsParamSearch,
        ignoreRevlogsBeforeDate: ignoreRevlogsBeforeDate,
        cardStateCustomizer: cardStateCustomizer,
        desiredRetention: desiredRetention,
        historicalRetention: historicalRetention,
        updateDeckDesiredRetention: updateDeckDesiredRetention,
        deckDesiredRetention: deckDesiredRetention,
        fsrsReschedule: fsrsReschedule,
        fsrsEnabled: fsrsEnabled,
        easyDaysPercentages: easyDaysPercentages,
        learnSteps: learnSteps,
        newCardInsertOrder: newCardInsertOrder,
        newCardGatherPriority: newCardGatherPriority,
        newCardSortOrder: newCardSortOrder,
        newMix: newMix,
        interdayLearningMix: interdayLearningMix,
        reviewOrder: reviewOrder,
        graduatingIntervalGood: graduatingIntervalGood,
        graduatingIntervalEasy: graduatingIntervalEasy,
        maximumReviewInterval: maximumReviewInterval,
        initialEase: initialEase,
        easyMultiplier: easyMultiplier,
        intervalMultiplier: intervalMultiplier,
        hardMultiplier: hardMultiplier,
        lapseMultiplier: lapseMultiplier,
        buryNew: buryNew,
        buryReviews: buryReviews,
        buryInterdayLearning: buryInterdayLearning,
        newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
        applyAllParentLimits: applyAllParentLimits,
        disableAutoplay: disableAutoplay,
        skipQuestionWhenReplayingAnswer: skipQuestionWhenReplayingAnswer,
        relearnSteps: relearnSteps,
        minimumLapseInterval: minimumLapseInterval,
        leechThreshold: leechThreshold,
        leechAction: leechAction,
      );
      await optimizeFsrsParametersForDeck(
        deck,
        onProgress: onProgress,
        shouldAbort: shouldAbort,
      );
      return;
    }
    await _storage.saveDeckOptionsAndOptimizeFsrsParametersForDeck(
      deck.exactId!,
      newPerDay: newPerDay,
      reviewsPerDay: reviewsPerDay,
      questionActionCode: autoAdvance.questionAction.code,
      answerActionCode: autoAdvance.answerAction.code,
      secondsToShowQuestion: autoAdvance.secondsToShowQuestion,
      secondsToShowAnswer: autoAdvance.secondsToShowAnswer,
      waitForAudio: autoAdvance.waitForAudio,
      capAnswerTimeToSecs: autoAdvance.timerOptions?.capAnswerTimeToSecs,
      showTimer: autoAdvance.timerOptions?.showTimer,
      stopTimerOnAnswer: autoAdvance.timerOptions?.stopTimerOnAnswer,
      updateDeckDailyLimitOverrides:
          autoAdvance.deckDailyLimitOverrides != null,
      deckDailyLimitOverridesDay:
          autoAdvance.deckDailyLimitOverrides?.collectionDay,
      deckNewLimit: autoAdvance.deckDailyLimitOverrides?.newLimit,
      deckReviewLimit: autoAdvance.deckDailyLimitOverrides?.reviewLimit,
      todayNewLimit: autoAdvance.deckDailyLimitOverrides?.newLimitToday,
      todayReviewLimit: autoAdvance.deckDailyLimitOverrides?.reviewLimitToday,
      fsrsParameters: fsrsParameters,
      fsrsParamSearch: fsrsParamSearch,
      ignoreRevlogsBeforeDate: ignoreRevlogsBeforeDate,
      cardStateCustomizer: cardStateCustomizer,
      desiredRetention: desiredRetention,
      historicalRetention: historicalRetention,
      updateDeckDesiredRetention: updateDeckDesiredRetention,
      deckDesiredRetention: deckDesiredRetention,
      fsrsReschedule: fsrsReschedule,
      fsrsEnabled: fsrsEnabled,
      easyDaysPercentages: easyDaysPercentages,
      learnSteps: learnSteps,
      newCardInsertOrder: newCardInsertOrder,
      newCardGatherPriority: newCardGatherPriority,
      newCardSortOrder: newCardSortOrder,
      newMix: newMix,
      interdayLearningMix: interdayLearningMix,
      reviewOrder: reviewOrder,
      graduatingIntervalGood: graduatingIntervalGood,
      graduatingIntervalEasy: graduatingIntervalEasy,
      maximumReviewInterval: maximumReviewInterval,
      initialEase: initialEase,
      easyMultiplier: easyMultiplier,
      intervalMultiplier: intervalMultiplier,
      hardMultiplier: hardMultiplier,
      lapseMultiplier: lapseMultiplier,
      buryNew: buryNew,
      buryReviews: buryReviews,
      buryInterdayLearning: buryInterdayLearning,
      newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
      applyAllParentLimits: applyAllParentLimits,
      disableAutoplay: disableAutoplay,
      skipQuestionWhenReplayingAnswer: skipQuestionWhenReplayingAnswer,
      relearnSteps: relearnSteps,
      minimumLapseInterval: minimumLapseInterval,
      leechThreshold: leechThreshold,
      leechAction: leechAction,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
    );
  }

  @override
  Future<void> saveDeckOptions(
    DeckPickerDeck deck, {
    required int newPerDay,
    required int reviewsPerDay,
    required DeckAutoAdvanceOptions autoAdvance,
    List<double>? fsrsParameters,
    String? fsrsParamSearch,
    String? ignoreRevlogsBeforeDate,
    String? cardStateCustomizer,
    double? desiredRetention,
    double? historicalRetention,
    bool updateDeckDesiredRetention = false,
    double? deckDesiredRetention,
    bool fsrsReschedule = false,
    bool? fsrsEnabled,
    List<double>? easyDaysPercentages,
    List<double>? learnSteps,
    int? newCardInsertOrder,
    int? newCardGatherPriority,
    int? newCardSortOrder,
    int? newMix,
    int? interdayLearningMix,
    int? reviewOrder,
    int? graduatingIntervalGood,
    int? graduatingIntervalEasy,
    int? maximumReviewInterval,
    double? initialEase,
    double? easyMultiplier,
    double? intervalMultiplier,
    double? hardMultiplier,
    double? lapseMultiplier,
    bool? buryNew,
    bool? buryReviews,
    bool? buryInterdayLearning,
    bool? newCardsIgnoreReviewLimit,
    bool? applyAllParentLimits,
    bool? disableAutoplay,
    bool? skipQuestionWhenReplayingAnswer,
    List<double>? relearnSteps,
    int? minimumLapseInterval,
    int? leechThreshold,
    DeckConfig_Config_LeechAction? leechAction,
  }) async {
    if (collections.coreOwnsCollection) {
      final id = deck.exactId ?? Int64(deck.id);
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final storedDeck = await services.getDeck(id);
        if (!storedDeck.hasNormal()) {
          throw StateError('normal deck required: $id');
        }
        final configId = storedDeck.normal.configId;
        final config = await services.getDeckConfig(configId);
        if (!config.hasConfig()) {
          config.config = deck_config_proto.DeckConfig_Config();
        }
        final inner = config.config;
        final update = await services.getDeckConfigsForUpdate(id);
        inner
          ..newPerDay = newPerDay
          ..reviewsPerDay = reviewsPerDay
          ..questionAction =
              deck_config_proto.DeckConfig_Config_QuestionAction.valueOf(
                autoAdvance.questionAction.code,
              ) ??
              (throw ArgumentError('unsupported question action'))
          ..answerAction =
              deck_config_proto.DeckConfig_Config_AnswerAction.valueOf(
                autoAdvance.answerAction.code,
              ) ??
              (throw ArgumentError('unsupported answer action'))
          ..secondsToShowQuestion = autoAdvance.secondsToShowQuestion
          ..secondsToShowAnswer = autoAdvance.secondsToShowAnswer
          ..waitForAudio = autoAdvance.waitForAudio;
        if (fsrsParameters != null) {
          inner.fsrsParams4.clear();
          inner.fsrsParams5.clear();
          inner.fsrsParams6.clear();
          switch (fsrsParameters.length) {
            case 17:
              inner.fsrsParams4.addAll(fsrsParameters);
            case 19:
              inner.fsrsParams5.addAll(fsrsParameters);
            case 21:
              inner.fsrsParams6.addAll(fsrsParameters);
            default:
              throw ArgumentError.value(fsrsParameters, 'fsrsParameters');
          }
        }
        if (fsrsParamSearch != null) inner.paramSearch = fsrsParamSearch;
        if (ignoreRevlogsBeforeDate != null) {
          _fsrsIgnoreRevlogsBefore(ignoreRevlogsBeforeDate);
          inner.ignoreRevlogsBeforeDate = ignoreRevlogsBeforeDate;
        }
        if (desiredRetention != null) inner.desiredRetention = desiredRetention;
        if (historicalRetention != null) {
          inner.historicalRetention = historicalRetention;
        }
        if (easyDaysPercentages != null) {
          if (easyDaysPercentages.length != 7 ||
              easyDaysPercentages.any(
                (value) => !value.isFinite || value < 0 || value > 1,
              )) {
            throw ArgumentError.value(
              easyDaysPercentages,
              'easyDaysPercentages',
            );
          }
          inner.easyDaysPercentages
            ..clear()
            ..addAll(easyDaysPercentages);
        }
        if (learnSteps != null) {
          inner.learnSteps
            ..clear()
            ..addAll(learnSteps);
        }
        if (relearnSteps != null) {
          inner.relearnSteps
            ..clear()
            ..addAll(relearnSteps);
        }
        if (newCardInsertOrder != null) {
          final value = deck_config_proto
              .DeckConfig_Config_NewCardInsertOrder.valueOf(newCardInsertOrder);
          if (value == null) throw ArgumentError.value(newCardInsertOrder);
          inner.newCardInsertOrder = value;
        }
        if (newCardGatherPriority != null) {
          final value =
              deck_config_proto.DeckConfig_Config_NewCardGatherPriority.valueOf(
                newCardGatherPriority,
              );
          if (value == null) throw ArgumentError.value(newCardGatherPriority);
          inner.newCardGatherPriority = value;
        }
        if (newCardSortOrder != null) {
          final value = deck_config_proto
              .DeckConfig_Config_NewCardSortOrder.valueOf(newCardSortOrder);
          if (value == null) throw ArgumentError.value(newCardSortOrder);
          inner.newCardSortOrder = value;
        }
        if (newMix != null) {
          final value = deck_config_proto.DeckConfig_Config_ReviewMix.valueOf(
            newMix,
          );
          if (value == null) throw ArgumentError.value(newMix);
          inner.newMix = value;
        }
        if (interdayLearningMix != null) {
          final value = deck_config_proto.DeckConfig_Config_ReviewMix.valueOf(
            interdayLearningMix,
          );
          if (value == null) throw ArgumentError.value(interdayLearningMix);
          inner.interdayLearningMix = value;
        }
        if (reviewOrder != null) {
          final value = deck_config_proto
              .DeckConfig_Config_ReviewCardOrder.valueOf(reviewOrder);
          if (value == null) throw ArgumentError.value(reviewOrder);
          inner.reviewOrder = value;
        }
        if (graduatingIntervalGood != null) {
          inner.graduatingIntervalGood = graduatingIntervalGood;
        }
        if (graduatingIntervalEasy != null) {
          inner.graduatingIntervalEasy = graduatingIntervalEasy;
        }
        if (maximumReviewInterval != null) {
          inner.maximumReviewInterval = maximumReviewInterval;
        }
        if (initialEase != null) inner.initialEase = initialEase;
        if (easyMultiplier != null) inner.easyMultiplier = easyMultiplier;
        if (intervalMultiplier != null) {
          inner.intervalMultiplier = intervalMultiplier;
        }
        if (hardMultiplier != null) inner.hardMultiplier = hardMultiplier;
        if (lapseMultiplier != null) inner.lapseMultiplier = lapseMultiplier;
        if (buryNew != null) inner.buryNew = buryNew;
        if (buryReviews != null) inner.buryReviews = buryReviews;
        if (buryInterdayLearning != null) {
          inner.buryInterdayLearning = buryInterdayLearning;
        }
        if (disableAutoplay != null) inner.disableAutoplay = disableAutoplay;
        if (skipQuestionWhenReplayingAnswer != null) {
          inner.skipQuestionWhenReplayingAnswer =
              skipQuestionWhenReplayingAnswer;
        }
        if (autoAdvance.timerOptions case final timer?) {
          inner
            ..capAnswerTimeToSecs = timer.capAnswerTimeToSecs
            ..showTimer = timer.showTimer
            ..stopTimerOnAnswer = timer.stopTimerOnAnswer;
        }
        if (minimumLapseInterval != null) {
          inner.minimumLapseInterval = minimumLapseInterval;
        }
        if (leechThreshold != null) inner.leechThreshold = leechThreshold;
        if (leechAction != null) inner.leechAction = leechAction;
        final overrides = autoAdvance.deckDailyLimitOverrides;
        final currentLimits = update.currentDeck.limits;
        final limits =
            deck_config_proto.DeckConfigsForUpdate_CurrentDeck_Limits(
              review: overrides == null
                  ? currentLimits.review
                  : overrides.reviewLimit,
              new_2: overrides == null
                  ? currentLimits.new_2
                  : overrides.newLimit,
              reviewToday: overrides == null
                  ? currentLimits.reviewToday
                  : overrides.reviewLimitToday,
              newToday: overrides == null
                  ? currentLimits.newToday
                  : overrides.newLimitToday,
              reviewTodayActive: overrides != null
                  ? overrides.reviewLimitToday != null
                  : currentLimits.reviewTodayActive,
              newTodayActive: overrides != null
                  ? overrides.newLimitToday != null
                  : currentLimits.newTodayActive,
              desiredRetention: updateDeckDesiredRetention
                  ? deckDesiredRetention
                  : (storedDeck.normal.hasDesiredRetention()
                        ? storedDeck.normal.desiredRetention
                        : null),
            );
        await services.updateDeckConfigs(
          deck_config_proto.UpdateDeckConfigsRequest(
            targetDeckId: id,
            configs: [config],
            mode: deck_config_proto
                .UpdateDeckConfigsMode
                .UPDATE_DECK_CONFIGS_MODE_NORMAL,
            cardStateCustomizer:
                cardStateCustomizer ?? update.cardStateCustomizer,
            limits: limits,
            newCardsIgnoreReviewLimit:
                newCardsIgnoreReviewLimit ?? update.newCardsIgnoreReviewLimit,
            fsrs: fsrsEnabled ?? update.fsrs,
            applyAllParentLimits:
                applyAllParentLimits ?? update.applyAllParentLimits,
            fsrsReschedule: fsrsReschedule,
            fsrsHealthCheck: update.fsrsHealthCheck,
          ),
        );
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.updateDeckOptions(
      deck.exactId ?? Int64(deck.id),
      newPerDay: newPerDay,
      reviewsPerDay: reviewsPerDay,
      questionActionCode: autoAdvance.questionAction.code,
      answerActionCode: autoAdvance.answerAction.code,
      secondsToShowQuestion: autoAdvance.secondsToShowQuestion,
      secondsToShowAnswer: autoAdvance.secondsToShowAnswer,
      waitForAudio: autoAdvance.waitForAudio,
      capAnswerTimeToSecs: autoAdvance.timerOptions?.capAnswerTimeToSecs,
      showTimer: autoAdvance.timerOptions?.showTimer,
      stopTimerOnAnswer: autoAdvance.timerOptions?.stopTimerOnAnswer,
      updateDeckDailyLimitOverrides:
          autoAdvance.deckDailyLimitOverrides != null,
      deckDailyLimitOverridesDay:
          autoAdvance.deckDailyLimitOverrides?.collectionDay,
      deckNewLimit: autoAdvance.deckDailyLimitOverrides?.newLimit,
      deckReviewLimit: autoAdvance.deckDailyLimitOverrides?.reviewLimit,
      todayNewLimit: autoAdvance.deckDailyLimitOverrides?.newLimitToday,
      todayReviewLimit: autoAdvance.deckDailyLimitOverrides?.reviewLimitToday,
      fsrsParameters: fsrsParameters,
      fsrsParamSearch: fsrsParamSearch,
      ignoreRevlogsBeforeDate: ignoreRevlogsBeforeDate,
      cardStateCustomizer: cardStateCustomizer,
      desiredRetention: desiredRetention,
      historicalRetention: historicalRetention,
      updateDeckDesiredRetention: updateDeckDesiredRetention,
      deckDesiredRetention: deckDesiredRetention,
      fsrsReschedule: fsrsReschedule,
      fsrsEnabled: fsrsEnabled,
      easyDaysPercentages: easyDaysPercentages,
      learnSteps: learnSteps,
      newCardInsertOrder: newCardInsertOrder,
      newCardGatherPriority: newCardGatherPriority,
      newCardSortOrder: newCardSortOrder,
      newMix: newMix,
      interdayLearningMix: interdayLearningMix,
      reviewOrder: reviewOrder,
      graduatingIntervalGood: graduatingIntervalGood,
      graduatingIntervalEasy: graduatingIntervalEasy,
      buryNew: buryNew,
      buryReviews: buryReviews,
      buryInterdayLearning: buryInterdayLearning,
      newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
      applyAllParentLimits: applyAllParentLimits,
      disableAutoplay: disableAutoplay,
      skipQuestionWhenReplayingAnswer: skipQuestionWhenReplayingAnswer,
      relearnSteps: relearnSteps,
      minimumLapseInterval: minimumLapseInterval,
      leechThreshold: leechThreshold,
      leechAction: leechAction,
    );
  }

  @override
  Stream<Object> get undoHistoryStatusOwnerChanges =>
      collections.coreOwnsCollection
      ? collections.coreAdvisoryChanges
      : collections.sqliteViewChanges;

  @override
  Object get undoHistoryStatusOwnerEpoch => collections.coreOwnsCollection
      ? collections.coreAdvisoryEpoch
      : collections.sqliteViewEpoch;

  @override
  bool get undoHistoryStatusUsesAsyncRead => collections.coreOwnsCollection;

  @override
  bool undoHistoryStatusOwnerReadyFor(String? visibleProfileId) =>
      visibleProfileId != null &&
      collections.openProfileId?.value == visibleProfileId &&
      (collections.coreOwnsCollection
          ? collections.coreAdvisoryReady
          : collections.sqliteViewReady &&
                !collections.sqliteViewTransitionPending);

  @override
  DeckPickerUndoHistorySnapshot? Function()? captureUndoHistoryStatus(
    String? visibleProfileId,
  ) => _captureSqliteUndoHistory(visibleProfileId)?.read;

  ({bool Function() isCurrent, DeckPickerUndoHistorySnapshot? Function() read})?
  _captureSqliteUndoHistory(String? visibleProfileId) {
    final owner = collections.storage;
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.sqliteViewEpoch;
    if (collections.coreOwnsCollection ||
        !collections.sqliteViewReady ||
        collections.sqliteViewTransitionPending ||
        owner == null ||
        profile == null ||
        visibleProfileId != profile.toString()) {
      return null;
    }

    bool isCurrent() =>
        collections.sqliteViewReady &&
        !collections.sqliteViewTransitionPending &&
        collections.openProfileId == profile &&
        identical(collections.storage, owner) &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.sqliteViewEpoch, epoch);
    DeckPickerUndoHistorySnapshot? read() {
      if (!isCurrent()) return null;
      final snapshot = DeckPickerUndoHistorySnapshot(
        canUndo: owner.canUndoCollectionOperation,
        canRedo: owner.canRedoCollectionOperation,
        undoLabel: owner.collectionUndoLabel,
        redoLabel: owner.collectionRedoLabel,
        undoIsCustom: owner.collectionUndoIsCustom,
        redoIsCustom: owner.collectionRedoIsCustom,
        generation: owner.collectionUndoGeneration,
      );
      return isCurrent() ? snapshot : null;
    }

    // Do not enqueue observation of an in-memory status on the collection
    // lifecycle queue. Its admission epoch, pending flag and exact handle
    // fence capture and every later synchronous read, with no await between
    // the freshness check and access to that handle.
    return isCurrent() ? (isCurrent: isCurrent, read: read) : null;
  }

  @override
  DeckPickerUndoHistoryLease? captureUndoHistoryView(String? visibleProfileId) {
    if (!collections.coreOwnsCollection) {
      final lease = _captureSqliteUndoHistory(visibleProfileId);
      if (lease == null) return null;
      return DeckPickerUndoHistoryLease(
        isCurrent: lease.isCurrent,
        read: (stillCurrent) => stillCurrent() ? lease.read() : null,
        readSync: lease.read,
      );
    }
    final profile = collections.openProfileId;
    final backend = collections.coreBackend;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.coreAdvisoryEpoch;
    bool current() =>
        profile != null &&
        visibleProfileId == profile.value &&
        backend != null &&
        collections.openProfileId == profile &&
        collections.isOpenFor(profile) &&
        identical(collections.coreBackend, backend) &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.coreAdvisoryEpoch, epoch) &&
        collections.coreAdvisoryReady;
    if (!current()) return null;

    Future<DeckPickerUndoHistorySnapshot?> read(
      bool Function() stillCurrent,
    ) async {
      bool admitted() => current() && stillCurrent();
      try {
        if (!admitted()) return null;
        final expectedPath = await collections.currentCoreCollectionLocation();
        if (!admitted()) return null;
        final snapshot = await collections.withCoreCollection((actual, path) async {
          // The runtime awaits its collection path before calling us. A
          // request captured for the old handle/path must not even dispatch
          // GetUndoStatus to a successor, including same-profile reopen.
          if (!admitted() ||
              !identical(actual, backend) ||
              path != expectedPath) {
            return null;
          }
          final status = await _coreServices(actual).getUndoStatus();
          if (!admitted()) return null;
          return DeckPickerUndoHistorySnapshot(
            canUndo: status.undo.isNotEmpty,
            canRedo: status.redo.isNotEmpty,
            undoLabel: status.undo.isEmpty ? null : status.undo,
            redoLabel: status.redo.isEmpty ? null : status.redo,
            undoIsCustom: false,
            redoIsCustom: false,
            generation: status.lastStep,
            labelsAlreadyLocalized: true,
          );
        }, exclusive: true);
        return admitted() ? snapshot : null;
      } on Object {
        // A failure is not an empty undo stack. Do not fall back to the
        // contextual operation cache, which may contain a synthetic label.
        return null;
      }
    }

    return DeckPickerUndoHistoryLease(isCurrent: current, read: read);
  }

  @override
  bool get canUndoCollectionOperation => collections.coreOwnsCollection
      ? (_coreUndoStatus?.undo.isNotEmpty ?? false)
      : _storage.canUndoCollectionOperation;

  @override
  bool get canRedoCollectionOperation => collections.coreOwnsCollection
      ? (_coreUndoStatus?.redo.isNotEmpty ?? false)
      : _storage.canRedoCollectionOperation;

  @override
  String? get collectionUndoLabel => collections.coreOwnsCollection
      ? (_coreUndoStatus?.undo.isEmpty ?? true ? null : _coreUndoStatus!.undo)
      : _storage.collectionUndoLabel;

  @override
  String? get collectionRedoLabel => collections.coreOwnsCollection
      ? (_coreUndoStatus?.redo.isEmpty ?? true ? null : _coreUndoStatus!.redo)
      : _storage.collectionRedoLabel;

  @override
  bool get collectionUndoIsCustom =>
      collections.coreOwnsCollection ? false : _storage.collectionUndoIsCustom;

  @override
  bool get collectionRedoIsCustom =>
      collections.coreOwnsCollection ? false : _storage.collectionRedoIsCustom;

  @override
  int get collectionUndoGeneration => collections.coreOwnsCollection
      ? _coreUndoGeneration
      : _storage.collectionUndoGeneration;

  @override
  bool get collectionUndoHasEntryAtCurrentGeneration =>
      collections.coreOwnsCollection
      ? (_coreUndoStatus?.undo.isNotEmpty ?? false)
      : _storage.collectionUndoHasEntryAtCurrentGeneration;

  @override
  Future<void> undoLastCollectionOperation() async {
    if (!collections.coreOwnsCollection) {
      await _storage.undoLastCollectionOperation();
      return;
    }
    final epoch = _coreUndoStatusEpoch;
    final result = await collections.withCoreCollection(
      (backend, _) => _coreServices(backend).undoCollection(),
    );
    if (epoch != _coreUndoStatusEpoch) return;
    _coreUndoStatus = result.newStatus;
    _coreUndoGeneration++;
  }

  @override
  Future<void> redoLastCollectionOperation() async {
    if (!collections.coreOwnsCollection) {
      await _storage.redoLastCollectionOperation();
      return;
    }
    final epoch = _coreUndoStatusEpoch;
    final result = await collections.withCoreCollection(
      (backend, _) => _coreServices(backend).redoCollection(),
    );
    if (epoch != _coreUndoStatusEpoch) return;
    _coreUndoStatus = result.newStatus;
    _coreUndoGeneration++;
  }

  @override
  bool Function() captureDeckDeletionTarget(String? visibleProfileId) {
    final profile = collections.openProfileId;
    final owner = collections.coreBackend ?? collections.storage;
    return () =>
        profile != null &&
        (visibleProfileId == null || profile.toString() == visibleProfileId) &&
        owner != null &&
        collections.openProfileId == profile &&
        identical(collections.coreBackend ?? collections.storage, owner);
  }

  @override
  Future<ConfirmedDeckDeletion> prepareDeckDeletion(
    DeckPickerDeck deck,
    Set<Int64> expectedDeckIds,
  ) async {
    final id = deck.exactId ?? Int64(deck.id);
    final expected = Set<Int64>.unmodifiable(expectedDeckIds);
    final profile = collections.openProfileId;
    if (profile == null || !expected.contains(id)) {
      throw StateError('No active collection or invalid deletion scope.');
    }

    void checkIds(Iterable<Int64> actual) {
      final current = actual.toSet();
      if (current.length != expected.length || !current.containsAll(expected)) {
        throw StateError('The deck changed before deletion.');
      }
    }

    if (collections.coreOwnsCollection) {
      final owner = collections.coreBackend;
      if (owner == null) throw StateError('The active collection changed.');

      Future<void> validate(
        CoreBackendTransport backend,
        CoreCollectionServices services,
      ) async {
        if (!identical(backend, owner) ||
            collections.openProfileId != profile) {
          throw StateError('The active collection changed.');
        }
        final root = await services.getDeck(id);
        if (root.name.replaceAll('\x1f', '::') != deck.name ||
            root.hasFiltered() != deck.filtered) {
          throw StateError('The deck changed before deletion.');
        }
        final tree = await services.deckTree(
          deck_proto.DeckTreeRequest(
            now: Int64(DateTime.now().millisecondsSinceEpoch ~/ 1000),
          ),
        );
        DeckTreeNode? find(DeckTreeNode node) {
          if (node.deckId == id) return node;
          for (final child in node.children) {
            final match = find(child);
            if (match != null) return match;
          }
          return null;
        }

        Iterable<Int64> ids(DeckTreeNode node) sync* {
          yield node.deckId;
          for (final child in node.children) {
            yield* ids(child);
          }
        }

        final subtree = find(tree);
        if (subtree == null) {
          throw StateError('The deck changed before deletion.');
        }
        checkIds(ids(subtree));
      }

      await collections.withCoreCollection((backend, _) async {
        await validate(backend, _coreServices(backend));
      }, exclusive: true);
      return (defaultDeckName) async {
        final result = await collections.withCoreCollection((backend, _) async {
          final services = _coreServices(backend);
          // The active profile and complete subtree must still match consent.
          // No other app Core call may interleave between validate and remove.
          await validate(backend, services);
          return services.removeDecks([id]);
        }, exclusive: true);
        if (identical(collections.coreBackend, owner) &&
            collections.openProfileId == profile &&
            (result.count > 0 || result.changes.deck || result.changes.card)) {
          await _refreshCoreUndoStatus(mutation: true);
        }
        return DeckPickerDeletionResult(
          deckName: deck.name,
          cardsDeleted: result.count,
          collectionUndoGeneration: _coreUndoGeneration,
        );
      };
    }

    final storage = _storage;
    final root = storage.decks.getDeck(id);
    if (root == null ||
        root.name.replaceAll('\x1f', '::') != deck.name ||
        (root.kind is FilteredDeckKind) != deck.filtered) {
      throw StateError('The deck changed before deletion.');
    }
    checkIds(storage.decks.deckWithChildren(id).map((deck) => deck.id));
    return (defaultDeckName) async {
      final result = await collections.withCapturedSqliteCollection(
        profile,
        storage,
        (owner) => owner.removeDeckAndChildren(
          id,
          defaultDeckName: defaultDeckName,
          expectedDeckIds: expected,
          expectedDeckName: deck.name,
          expectedFiltered: deck.filtered,
        ),
      );
      return DeckPickerDeletionResult(
        deckName: result.deckName,
        cardsDeleted: result.cardsDeleted,
        collectionUndoGeneration: result.collectionUndoGeneration,
        persistenceWarning: result.persistenceWarning,
      );
    };
  }

  @override
  Future<DeckPickerDeletionResult> deleteDeck(
    DeckPickerDeck deck, {
    required String defaultDeckName,
  }) async {
    if (collections.coreOwnsCollection) {
      final deckId = deck.exactId ?? Int64(deck.id);
      final result = await collections.withCoreCollection(
        (backend, _) => _coreServices(backend).removeDecks([deckId]),
      );
      if (result.count > 0 || result.changes.deck || result.changes.card) {
        await _refreshCoreUndoStatus(mutation: true);
      }
      return DeckPickerDeletionResult(
        deckName: deck.name,
        cardsDeleted: result.count,
        collectionUndoGeneration: _coreUndoGeneration,
      );
    }
    final result = await _storage.removeDeckAndChildren(
      deck.exactId ?? Int64(deck.id),
      defaultDeckName: defaultDeckName,
    );
    return DeckPickerDeletionResult(
      deckName: result.deckName,
      cardsDeleted: result.cardsDeleted,
      collectionUndoGeneration: result.collectionUndoGeneration,
      persistenceWarning: result.persistenceWarning,
    );
  }

  @override
  Future<DeckPickerUnburyResult> unburyDeck(DeckPickerDeck deck) async {
    if (collections.coreOwnsCollection) {
      final deckId = deck.exactId ?? Int64(deck.id);
      final unburied = await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final matching = await services.searchCards(
          '${deckSearch(deck.name)} is:buried',
        );
        await services.unburyDeck(deckId);
        return matching.ids.length;
      });
      if (unburied > 0) await _refreshCoreUndoStatus(mutation: true);
      return DeckPickerUnburyResult(
        deckName: deck.name,
        cardsUnburied: unburied,
        collectionUndoGeneration: _coreUndoGeneration,
      );
    }
    final result = await _storage.unburyDeck(deck.exactId ?? Int64(deck.id));
    return DeckPickerUnburyResult(
      deckName: result.deckName,
      cardsUnburied: result.cardsUnburied,
      collectionUndoGeneration: result.collectionUndoGeneration,
      persistenceWarning: result.persistenceWarning,
    );
  }

  @override
  Future<void> emptyFilteredDeck(DeckPickerDeck deck) async {
    await performAction(
      DeckPickerAction.emptyFilteredDeck,
      deck.exactId ?? Int64(deck.id),
    );
  }

  @override
  Future<void> rebuildFilteredDeck(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      await performAction(DeckPickerAction.rebuildFilteredDeck, id);
      return;
    }
    final stored = _storage.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind case FilteredDeckKind(:final value)) {
      await _storage.buildFilteredDeck(
        deck_proto.FilteredDeckForUpdate(
          id: id,
          name: stored.name,
          config: value.deepCopy(),
          allowEmpty: true,
        ),
      );
      return;
    }
    throw StateError('filtered deck required: $id');
  }

  @override
  bool isDeckNameAvailable(DeckPickerDeck deck, String name) {
    if (name.trim().isEmpty) return false;
    if (collections.coreOwnsCollection) return true;
    final storage = _storage;
    final normalized = normalizeDeckName(name).replaceAll('::', '\x1f');
    final existingId = storage.decks.getDeckId(normalized);
    final deckId = deck.exactId ?? Int64(deck.id);
    return existingId == null || existingId == deckId;
  }

  @override
  Future<void> renameDeck(DeckPickerDeck deck, String name) async {
    final deckId = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      await collections.withCoreCollection(
        (backend, _) => _coreServices(backend).renameDeck(deckId, name),
      );
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.renameDeck(deckId, name);
  }

  @override
  bool isSubdeckNameAvailable(DeckPickerDeck parent, String name) {
    if (name.isEmpty || name.replaceAll('"', '').isEmpty) return false;
    if (collections.coreOwnsCollection) return true;
    final storage = _storage;
    final parentDeck = storage.decks.getDeck(
      parent.exactId ?? Int64(parent.id),
    );
    if (parentDeck == null || parentDeck.kind is FilteredDeckKind) return true;
    final fullName = normalizeDeckName('${parentDeck.name}::$name');
    final nativeName = fullName.replaceAll('::', '\x1f');
    return storage.decks.getDeckId(nativeName) == null;
  }

  @override
  Future<void> createSubdeck(DeckPickerDeck parent, String name) async {
    if (collections.coreOwnsCollection) {
      final fullName = normalizeDeckName('${parent.name}::$name');
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final deck = await services.newDeck();
        deck.name = fullName;
        await services.addDeck(deck);
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.createSubdeck(parent.exactId ?? Int64(parent.id), name);
  }

  @override
  Future<void> createDeck(String name) async {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (collections.coreOwnsCollection) {
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final deck = await services.newDeck();
        deck.name = normalizeDeckName(name);
        await services.addDeck(deck);
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.getOrCreateNormalDeckUndoable(name);
  }

  @override
  Future<void> createSharedDeck() => Future.error(
    UnsupportedError('Shared deck downloads are not implemented yet.'),
  );

  @override
  Future<
    ({
      FilteredDeckOptions options,
      Future<void> Function(FilteredDeckRequest) save,
    })
  >
  editFilteredDeck(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    final owner = collections.coreBackend ?? collections.storage;
    Future<deck_proto.Deck_Filtered> load() async {
      if (owner == null ||
          !identical(owner, collections.coreBackend ?? collections.storage)) {
        throw StateError('Profile changed');
      }
      if (collections.coreOwnsCollection) {
        final current = await collections.withCoreCollection(
          (backend, _) => _coreServices(backend).getDeck(id),
        );
        if (!current.hasFiltered() ||
            current.name.replaceAll('\x1f', '::') != deck.name) {
          throw StateError('Filtered deck changed');
        }
        return current.filtered.deepCopy();
      }
      final current = _storage.decks.getDeck(id);
      if (current == null ||
          current.name.replaceAll('\x1f', '::') != deck.name ||
          current.kind is! FilteredDeckKind) {
        throw StateError('Filtered deck changed');
      }
      return (current.kind as FilteredDeckKind).value.deepCopy();
    }

    final config = await load();
    final terms = config.searchTerms;
    if (terms.isEmpty ||
        terms.length > 2 ||
        terms.any(
          (term) =>
              term.unknownFields.hasField(3) ||
              !filteredDeckOrderOptions.any(
                (o) => o.orderNumber == term.order.value,
              ),
        )) {
      throw UnsupportedError('Unsupported filtered deck search terms');
    }
    SearchTermState term(int i) => SearchTermState(
      search: terms[i].search,
      limit: terms[i].limit.toString(),
      index: terms[i].order.value,
    );
    return (
      options: FilteredDeckOptions(
        name: deck.name,
        title: deck.name,
        filter1State: term(0),
        filter2State: terms.length > 1 ? term(1) : const SearchTermState(),
        isSecondFilterEnabled: terms.length > 1,
        shouldReschedule: config.reschedule,
        delayAgain: config.previewAgainSecs.toString(),
        delayHard: config.previewHardSecs.toString(),
        delayGood: config.previewGoodSecs.toString(),
      ),
      save: (FilteredDeckRequest request) async {
        if ((await load()) != config) {
          throw StateError('Filtered deck settings changed');
        }
        await _saveFilteredDeck(request, id, config);
      },
    );
  }

  @override
  Future<void> buildFilteredDeck(FilteredDeckRequest request) =>
      _saveFilteredDeck(request, Int64.ZERO, null);

  Future<void> _saveFilteredDeck(
    FilteredDeckRequest request,
    Int64 id,
    deck_proto.Deck_Filtered? original,
  ) async {
    int parsedLimit(String value) {
      final parsed = int.tryParse(value);
      if (parsed == null || parsed < 0 || parsed > 0x7fffffff) {
        throw ArgumentError.value(
          value,
          'limit',
          'expected a signed 32-bit integer',
        );
      }
      return parsed;
    }

    final term1 = deck_proto.Deck_Filtered_SearchTerm(
      search: request.search1,
      limit: parsedLimit(request.limit1),
      order:
          deck_proto.Deck_Filtered_SearchTerm_Order.valueOf(request.order1) ??
          deck_proto.Deck_Filtered_SearchTerm_Order.OLDEST_REVIEWED_FIRST,
    );
    final terms = <deck_proto.Deck_Filtered_SearchTerm>[term1];
    if (request.secondFilterEnabled) {
      terms.add(
        deck_proto.Deck_Filtered_SearchTerm(
          search: request.search2,
          limit: parsedLimit(request.limit2),
          order:
              deck_proto.Deck_Filtered_SearchTerm_Order.valueOf(
                request.order2,
              ) ??
              deck_proto.Deck_Filtered_SearchTerm_Order.OLDEST_REVIEWED_FIRST,
        ),
      );
    }
    final config = original?.deepCopy() ?? deck_proto.Deck_Filtered();
    config.reschedule = request.shouldReschedule;
    for (var i = 0; i < terms.length; i++) {
      final term = terms[i];
      if (i >= config.searchTerms.length) {
        config.searchTerms.add(term);
      } else {
        config.searchTerms[i]
          ..search = term.search
          ..limit = term.limit
          ..order = term.order;
      }
    }
    if (config.searchTerms.length > terms.length) {
      config.searchTerms.removeLast();
    }
    config.previewAgainSecs = int.tryParse(request.delayAgain) ?? 60;
    config.previewHardSecs = int.tryParse(request.delayHard) ?? 600;
    config.previewGoodSecs = int.tryParse(request.delayGood) ?? 0;
    final coreRequest = deck_proto.FilteredDeckForUpdate(
      id: id,
      name: request.name,
      allowEmpty: request.allowEmpty,
      config: config,
    );
    if (collections.coreOwnsCollection) {
      await collections.withCoreCollection(
        (backend, _) =>
            _coreServices(backend).addOrUpdateFilteredDeck(coreRequest),
      );
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.buildFilteredDeck(coreRequest);
  }
}
