/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert' show HtmlEscape, HtmlEscapeMode, jsonDecode, utf8;

import 'package:flutter/services.dart' show Clipboard;
import 'package:pasteboard/pasteboard.dart' show Pasteboard;

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

import 'dart:typed_data';

import 'occlusion_editor.dart';

import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as nt;

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show CollectionSqliteStorage;
import 'package:anki_dart/anki_dart.dart';
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes_proto;
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;

import 'l10n/app_localizations.dart';
import 'card_template_editor_screen.dart';
import 'note_editor_media.dart';

/// Read the AnkiDroid legacy field metadata without modifying its raw bytes.
/// Only language[-script][-region] can be faithfully conveyed to Flutter's
/// locale hint. Undetermined languages, variants, extensions and malformed
/// values remain untouched. A syntactically valid hint does not guarantee
/// an installed or supporting input method.
Locale? noteFieldInputLocale(List<int> other) {
  if (other.isEmpty) return null;
  try {
    final metadata = jsonDecode(utf8.decode(other));
    if (metadata is! Map<String, dynamic>) return null;
    final tag = metadata['ad-hint-locale'];
    if (tag is! String) return null;
    final match = RegExp(
      r'^([A-Za-z]{2,3})(?:-([A-Za-z]{4}))?(?:-([A-Za-z]{2}|[0-9]{3}))?$',
    ).firstMatch(tag);
    if (match == null || match.end != tag.length) return null;
    final language = match.group(1)!.toLowerCase();
    if (language == 'und') return null;
    final script = match.group(2);
    return Locale.fromSubtags(
      languageCode: language,
      scriptCode: script == null
          ? null
          : '${script[0].toUpperCase()}${script.substring(1).toLowerCase()}',
      countryCode: match.group(3)?.toUpperCase(),
    );
  } on FormatException {
    return null;
  }
}

/// The fields and tag choices shown for one existing collection note.
final class NoteEditorContent {
  NoteEditorContent({
    this.owner,
    required List<String> labels,
    required List<String> values,
    List<Locale?>? fieldInputLocales,
    List<Int64>? fieldInputIds,
    this.fieldInputLifecycle,
    this.duplicateProvenance,
    this.ordinarySave,
    this.fieldStructure,
    List<String> tags = const [],
    List<String> availableTags = const [],
    this.notetypeId,
    this.isCloze = false,
    this.isImageOcclusion = false,
    this.imageFieldIndex,
    List<NewNoteEditorNoteType> noteTypes = const [],
  }) : labels = List.unmodifiable(labels),
       values = List.unmodifiable(values),
       fieldInputLocales = fieldInputLocales == null
           ? null
           : List.unmodifiable(fieldInputLocales),
       fieldInputIds = fieldInputIds == null
           ? null
           : List.unmodifiable(fieldInputIds),
       tags = List.unmodifiable(tags),
       availableTags = List.unmodifiable(availableTags),
       noteTypes = List.unmodifiable(noteTypes) {
    if (fieldInputLocales != null &&
        fieldInputLocales.length != labels.length) {
      throw ArgumentError('Input locale hints must align with note fields.');
    }
    if (fieldInputIds != null && fieldInputIds.length != labels.length) {
      throw ArgumentError(
        'Input field identities must align with note fields.',
      );
    }
    if (labels.length != values.length) {
      throw ArgumentError(
        'Note field labels and values must have equal length.',
      );
    }
  }

  final Object? owner;
  final List<String> labels;
  final List<String> values;
  final List<Locale?>? fieldInputLocales;
  final List<Int64>? fieldInputIds;

  /// Nonpersistent owner lifecycle captured with the ordered draft field IDs.
  final Object? fieldInputLifecycle;

  /// Exact local read view for advisory duplicate seeds, never a write lease.
  final NoteDuplicateProvenance? duplicateProvenance;
  final NoteEditorOrdinarySaveReceipt? ordinarySave;
  final NoteEditorFieldReceipt? fieldStructure;
  final List<String> tags;
  final List<String> availableTags;
  final Int64? notetypeId;
  final bool isCloze;
  final bool isImageOcclusion;
  final int? imageFieldIndex;
  final List<NewNoteEditorNoteType> noteTypes;

  NoteEditorContent withFieldInputLocales(List<Locale?>? locales) =>
      NoteEditorContent(
        owner: owner,
        labels: labels,
        values: values,
        fieldInputLocales: locales,
        fieldInputIds: fieldInputIds,
        fieldInputLifecycle: fieldInputLifecycle,
        duplicateProvenance: duplicateProvenance,
        ordinarySave: ordinarySave,
        fieldStructure: fieldStructure,
        tags: tags,
        availableTags: availableTags,
        notetypeId: notetypeId,
        isCloze: isCloze,
        isImageOcclusion: isImageOcclusion,
        imageFieldIndex: imageFieldIndex,
        noteTypes: noteTypes,
      );
}

/// Read-only, owner-bound refresh of an existing draft's locale metadata.
abstract interface class DraftFieldInputLocalePort {
  Future<List<Locale?>?> refreshDraftFieldInputLocales(
    NewNoteEditorDraft draft,
  );
}

/// Collection boundary used by the shared editor screen and its widget tests.
abstract interface class NoteEditorPort {
  Future<NoteEditorContent> loadNote(Int64 noteId);
  Future<void> saveNote(Int64 noteId, List<String> fields, List<String> tags);
}

/// Opt-in only for the actual ordinary existing-note controller. Reviewer
/// wrappers and legacy/special editors keep their existing delegation.
abstract interface class NoteEditorOrdinarySavePort {
  bool get requiresOrdinaryNoteSaveReceipt;
  Future<NoteEditorContent> loadOrdinaryNote(Int64 noteId);
}

/// Immutable, nonpersistent identity of the actual ordered SQLite fields.
/// Advisory UI equality is never the authority for a storage write.
abstract interface class NoteEditorFieldReceipt {
  bool get isCurrent;
  bool sameSourceAs(NoteEditorFieldReceipt other);
}

/// Real SQLite editor paths with captured field identities. Implementations
/// must hold actual collection ownership through their storage admission.
abstract interface class NoteEditorFieldConversionPort {
  Future<NoteEditorDraftConversion> prepareFieldConversion({
    required NoteEditorContent original,
    required Int64 noteId,
    required Int64 target,
    required void Function() verifyRoute,
  });

  Future<NoteEditorContent> convertNoteWithFieldReceipt({
    required NoteEditorDraftConversion prepared,
    required nt.ChangeNotetypeRequest mapping,
    required Int64 noteId,
    required Int64 target,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
    NoteEditorDraftMedia? media,
  });
}

final class NoteEditorImmediateMediaUnconfirmed implements Exception {
  const NoteEditorImmediateMediaUnconfirmed(this.filename, this.publishedKnown);
  final String filename;
  final bool publishedKnown;
}

abstract interface class NoteEditorFieldGuardedPort {
  bool get requiresNoteEditorFieldReceipt;

  Future<int> saveNewNoteWithFieldReceipt({
    required NewNoteEditorDraft draft,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
    NoteEditorDraftMedia? media,
  });

  Future<void> saveExistingNoteWithFieldMediaReceipt({
    required NoteEditorContent content,
    required Int64 noteId,
    required NoteEditorDraftMedia media,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
  });

  Future<NewNoteEditorDraft> changeNewNoteTypeWithFieldReceipt({
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
    NoteEditorDraftMedia? media,
  });

  Future<String> addImageWithFieldReceipt({
    required NoteEditorContent content,
    required PickedNoteImage image,
    required void Function() verifyRoute,
  });

  void acknowledgeImmediateImage({
    required NoteEditorContent content,
    required String filename,
    required void Function() verifyRoute,
  });
}

abstract interface class NoteEditorOrdinarySaveReceipt {
  Future<void> save(
    List<String> fields, List<String> tags, void Function() verifyRoute,
  );
}

/// The original ordinary save may have committed. Keep local text available
/// for copying or canceling, but never dispatch this receipt a second time.
final class NoteEditorOrdinarySaveUnconfirmed implements Exception {
  const NoteEditorOrdinarySaveUnconfirmed(this.cause, {this.requiresCollectionReopen = false});
  final Object cause;
  final bool requiresCollectionReopen;
}

final class _OrdinaryNoteSaveRouteWitness {
  _OrdinaryNoteSaveRouteWitness(this.route)
      : _animation = route.animation, _secondary = route.secondaryAnimation {
    _animation?.addStatusListener(_status);
    _secondary?.addStatusListener(_status);
    _secondary?.addListener(_observe);
    _observe();
  }

  final ModalRoute<dynamic> route;
  final Animation<double>? _animation;
  final Animation<double>? _secondary;
  bool _valid = true;
  bool _disposed = false;

  void _status(AnimationStatus _) => _observe();

  void _observe() {
    if (_disposed || !_valid) return;
    final animation = _animation;
    final secondary = _secondary;
    if (!route.isCurrent ||
        (animation != null && animation.status != AnimationStatus.completed) ||
        (secondary != null &&
            (secondary.status != AnimationStatus.dismissed || secondary.value != 0))) {
      _valid = false;
    }
  }

  void dependencyChanged(ModalRoute<dynamic>? actual, bool? current) {
    if (!identical(actual, route) || current != true) _valid = false;
    _observe();
  }

  bool get current {
    _observe();
    return _valid && !_disposed;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _valid = false;
    _animation?.removeStatusListener(_status);
    _secondary?.removeStatusListener(_status);
    _secondary?.removeListener(_observe);
  }
}

// A Dropdown route reports its chosen value when popped, before its
// reverse animation has necessarily completed. Wait only for that actual
// already-popping route; a new covering route can never authorize the action.
Future<void> awaitFieldEditorPickerRoute(
  ModalRoute<dynamic> route,
  bool Function() operationCurrent,
) async {
  if (!operationCurrent() || !route.isCurrent) {
    throw StateError('The note editor changed.');
  }
  final secondary = route.secondaryAnimation;
  if (secondary == null ||
      (secondary.status == AnimationStatus.dismissed && secondary.value == 0)) {
    return;
  }
  if (secondary.status != AnimationStatus.reverse) {
    throw StateError('The editor picker is not closing.');
  }
  final settled = Completer<void>();
  void observe() {
    if (settled.isCompleted) return;
    if (!operationCurrent() || !route.isCurrent ||
        (secondary.status != AnimationStatus.reverse &&
            secondary.status != AnimationStatus.dismissed)) {
      settled.completeError(StateError('The editor picker changed.'));
    } else if (secondary.status == AnimationStatus.dismissed && secondary.value == 0) {
      settled.complete();
    }
  }
  void status(AnimationStatus _) => observe();
  secondary.addStatusListener(status);
  secondary.addListener(observe);
  try {
    final completion = settled.future.timeout(const Duration(seconds: 2));
    observe();
    await completion;
  } finally {
    secondary.removeStatusListener(status);
    secondary.removeListener(observe);
  }
}

/// Tracks one owned conversion dialog and only the actual dropdown popup
/// routes constructed by its own item builders. An unrelated covering route
/// cannot make the old dialog confirmation current again.
final class FieldConversionDialogScope<T> {
  FieldConversionDialogScope._(this.sourceCurrent);
  final bool Function() sourceCurrent;
  late final DialogRoute<T> route;
  ModalRoute<dynamic>? _popup;
  bool _popupAttached = false;
  bool _valid = true, _closed = false, _accepted = false, _attached = false;
  bool get valid => _valid && sourceCurrent();

  void _observePopup() {
    final popup = _popup;
    if (popup == null || _closed || !_popupAttached) return;
    final secondary = popup.secondaryAnimation;
    if (secondary != null &&
        (secondary.status != AnimationStatus.dismissed || secondary.value != 0)) {
      _valid = false;
    }
    if (!popup.isCurrent && popup.animation?.status != AnimationStatus.reverse &&
        popup.animation?.status != AnimationStatus.dismissed) {
      _valid = false;
    }
  }

  void _popupStatus(AnimationStatus _) => _observePopup();
  void _observeRoute() {
    if (_closed || !_valid) return;
    if (!sourceCurrent()) {
      _valid = false;
      return;
    }
    final secondary = route.secondaryAnimation;
    final covered = secondary != null &&
        (secondary.status != AnimationStatus.dismissed || secondary.value != 0);
    if (_popup != null) {
      // The one exact child is allocated and recorded synchronously before
      // Navigator.push; no framework-private or arbitrary popup is admitted.
      _observePopup();
      return;
    }
    if (covered || (!route.isCurrent &&
        route.animation?.status != AnimationStatus.reverse &&
        !(_accepted && route.animation?.status == AnimationStatus.dismissed))) {
      _valid = false;
    }
  }

  void _routeStatus(AnimationStatus _) => _observeRoute();

  void _attach() {
    _attached = true;
    route.secondaryAnimation?.addListener(_observeRoute);
    route.secondaryAnimation?.addStatusListener(_routeStatus);
    route.animation?.addStatusListener(_routeStatus);
    _observeRoute();
  }

  void _releasePopup() {
    final popup = _popup;
    _popup = null;
    if (_popupAttached) {
      popup?.secondaryAnimation?.removeListener(_observePopup);
      popup?.secondaryAnimation?.removeStatusListener(_popupStatus);
      popup?.animation?.removeStatusListener(_popupStatus);
    }
    _popupAttached = false;
  }

  /// A guarded choice uses an explicitly owned modal rather than relying on
  /// DropdownButton.onTap (which Flutter invokes after its private push).
  /// A pointer click or normal keyboard activation reaches this same method.
  Future<R?> choose<R extends Object>({
    required BuildContext context,
    required String label,
    required List<(R, String)> options,
  }) async {
    _observeRoute();
    if (!valid || !route.isCurrent || _popup != null ||
        !identical(ModalRoute.of(context), route)) {
      _valid = false;
      return null;
    }
    final navigator = route.navigator!;
    var selected = false;
    late final DialogRoute<R> child;
    child = DialogRoute<R>(
      context: context,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (childContext) => SimpleDialog(
        key: const Key('field-conversion-choice-dialog'),
        title: Text(label),
        children: [
          for (final (i, option) in options.indexed)
            TextButton(
              key: ValueKey('field-conversion-choice-option-$i'),
              autofocus: i == 0,
              onPressed: () {
                _observePopup();
                if (!valid || !identical(_popup, child) || !child.isCurrent ||
                    selected) {
                  return;
                }
                selected = true;
                navigator.pop(option.$1);
              },
              child: Text(option.$2),
            ),
          TextButton(
            key: const Key('field-conversion-choice-cancel'),
            onPressed: () {
              if (child.isCurrent) navigator.pop();
            },
            child: Text(MaterialLocalizations.of(childContext).cancelButtonLabel),
          ),
        ],
      ),
    );
    _popup = child;
    try {
      final pending = navigator.push<R>(child);
      _popupAttached = true;
      child.secondaryAnimation?.addListener(_observePopup);
      child.secondaryAnimation?.addStatusListener(_popupStatus);
      child.animation?.addStatusListener(_popupStatus);
      _observePopup();
      final result = await pending;
      await child.completed;
      // The concrete child may already have disposed its animations.
      // Its secondary observer covered the actual interval; confirm the
      // original dialog has really returned before offering the value.
      if (!route.isCurrent || !sourceCurrent()) _valid = false;
      if (result != null && (!selected || !valid)) {
        _valid = false;
        return null;
      }
      return valid ? result : null;
    } on Object {
      _valid = false;
      rethrow;
    } finally {
      _releasePopup();
      _observeRoute();
    }
  }

  Widget choice<R extends Object>({
    required Key key,
    required String label,
    required R? value,
    required List<(R, String)> options,
    required ValueChanged<R> onChanged,
  }) =>
      Builder(
        builder: (context) {
          final selected = options.where((option) => option.$1 == value);
          final selectedLabel = selected.isEmpty ? label : selected.single.$2;
          return InputDecorator(
            decoration: InputDecoration(labelText: label),
            child: OutlinedButton(
              key: key,
              onPressed: () async {
                final result = await choose(
                  context: context, label: label, options: options,
                );
                if (result != null && context.mounted && valid && route.isCurrent) {
                  onChanged(result);
                }
              },
              child: Row(
                children: [
                  Expanded(child: Text(selectedLabel, overflow: TextOverflow.ellipsis)),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          );
        },
      );

  bool accept(T result) {
    _observeRoute();
    if (!valid || !route.isCurrent || _popup != null ||
        (route.secondaryAnimation?.value ?? 0) != 0 ||
        (route.secondaryAnimation != null &&
            route.secondaryAnimation!.status != AnimationStatus.dismissed) ||
        _accepted) {
      _valid = false;
      return false;
    }
    _accepted = true;
    route.navigator!.pop(result);
    return true;
  }

  void _dispose() {
    _closed = true;
    _releasePopup();
    if (_attached) {
      route.secondaryAnimation?.removeListener(_observeRoute);
      route.secondaryAnimation?.removeStatusListener(_routeStatus);
      route.animation?.removeStatusListener(_routeStatus);
    }
  }
}

/// Explicit own dialog route, including completion of its reverse animation.
/// The builder must call scope.accept for a non-null confirmed result.
Future<T?> showFieldConversionDialog<T>(
  BuildContext context, {
  required bool Function() sourceCurrent,
  required Widget Function(BuildContext, FieldConversionDialogScope<T>) builder,
}) async {
  if (!sourceCurrent() || ModalRoute.of(context)?.isCurrent != true) {
    throw StateError('The conversion editor changed.');
  }
  final navigator = Navigator.of(context, rootNavigator: true);
  final scope = FieldConversionDialogScope<T>._(sourceCurrent);
  final route = DialogRoute<T>(
    context: context,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    builder: (dialogContext) => builder(dialogContext, scope),
  );
  scope.route = route;
  try {
    final result = navigator.push<T>(route);
    scope._attach();
    final accepted = await result;
    await route.completed;
    if (accepted != null && (!scope._accepted || !scope.valid)) {
      throw StateError('The conversion dialog was covered or changed.');
    }
    return accepted;
  } finally {
    scope._dispose();
  }
}

/// Immutable only-for-advisory view; independent from locale hint metadata.
final class NoteDuplicateProvenance {
  NoteDuplicateProvenance({
    required this.owner,
    required this.profileId,
    required this.lifecycle,
    required this.epoch,
    required this.notetypeId,
    required this.isCloze,
    required this.isImageOcclusion,
    required List<Int64> fieldIds,
    required List<String> labels,
    required this.isCurrent,
  }) : fieldIds = List.unmodifiable(fieldIds),
       labels = List.unmodifiable(labels);

  final Object owner;
  final String profileId;
  final Object lifecycle;
  final Object epoch;
  final Int64 notetypeId;
  final bool isCloze;
  final bool isImageOcclusion;
  final List<Int64> fieldIds;
  final List<String> labels;
  final bool Function() isCurrent;

  bool matches(NoteDuplicateProvenance other) =>
      isCurrent() &&
      other.isCurrent() &&
      identical(owner, other.owner) &&
      profileId == other.profileId &&
      identical(lifecycle, other.lifecycle) &&
      identical(epoch, other.epoch) &&
      notetypeId == other.notetypeId &&
      isCloze == other.isCloze &&
      isImageOcclusion == other.isImageOcclusion &&
      listEquals(fieldIds, other.fieldIds) &&
      listEquals(labels, other.labels);
}

/// Read-only duplicate advisory captured at actual new draft admission.
/// It is not a save validator and never authorizes a collection mutation.
final class NewNoteDuplicateCheck {
  const NewNoteDuplicateCheck({
    required this.provenance,
    required this.changes,
    required this.check,
  });

  final NoteDuplicateProvenance provenance;
  bool Function() get isCurrent => provenance.isCurrent;
  final Stream<Object> changes;
  final Future<NoteFieldsCheckStatus?> Function(List<String>) check;
}

final class NewNoteEditorDraft {
  NewNoteEditorDraft({
    required this.notetypeId,
    required this.deckId,
    required this.content,
    this.noteTypes = const [],
    this.deckName = '',
    this.note,
    this.coreNote,
    this.pendingImageOcclusionCreation,
    this.owner,
    this.stickyFields = const <int>{},
    this.duplicateCheck,
  });

  final Int64 notetypeId;
  final Int64 deckId;
  final String deckName;
  final NoteEditorContent content;
  final List<NewNoteEditorNoteType> noteTypes;
  final models.Note? note;
  final notes_proto.Note? coreNote;
  final Object? owner;
  final Set<int> stickyFields;
  final NewNoteDuplicateCheck? duplicateCheck;
  PendingImageOcclusionCreation? pendingImageOcclusionCreation;

  NewNoteEditorDraft copyWith({
    required Int64 deckId,
    required String deckName,
    NoteEditorContent? refreshedContent,
  }) => NewNoteEditorDraft(
    notetypeId: notetypeId,
    deckId: deckId,
    deckName: deckName,
    content: refreshedContent ?? content,
    noteTypes: noteTypes,
    note: note,
    coreNote: coreNote,
    pendingImageOcclusionCreation: pendingImageOcclusionCreation,
    owner: owner,
    stickyFields: stickyFields,
    duplicateCheck: duplicateCheck,
  );
}

final class PendingImageOcclusionCreation {
  PendingImageOcclusionCreation({
    required this.filename,
    required this.tag,
    required this.notetypeId,
    this.addAttempted = false,
    this.addConfirmed = false,
    required List<String> fields,
    required List<String> tags,
  }) : fields = List.unmodifiable(fields),
       tags = List.unmodifiable(tags);

  final String filename;
  final String tag;
  final Int64 notetypeId;
  final bool addAttempted;
  final bool addConfirmed;
  final List<String> fields;
  final List<String> tags;
}

/// A selectable note type for the shared new-note editor.
final class NewNoteEditorNoteType {
  const NewNoteEditorNoteType({required this.id, required this.name});

  final Int64 id;
  final String name;
}

/// A selectable regular deck for the shared new-note editor.
final class NewNoteEditorDeck {
  const NewNoteEditorDeck({required this.id, required this.name});

  final Int64 id;
  final String name;
}

abstract interface class DuplicateDraftPort {
  Future<NewNoteEditorDraft> duplicateDraft(Int64 type);
}

abstract interface class NewNoteEditorPort implements NoteEditorPort {
  Future<NewNoteEditorDraft> loadNewNote();
  Future<NewNoteEditorDraft> changeNewNoteType({
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
  });
  Future<List<NewNoteEditorDeck>> loadSelectableDecks();
  Future<NoteFieldsCheckResult> validateNewNote(
    Int64 notetypeId,
    List<String> fields,
  );
  Future<int> saveNewNote({
    required NewNoteEditorDraft draft,
    required List<String> fields,
    required List<String> tags,
  });
}

abstract interface class ExistingNoteTypeChangePort {
  bool get canChangeExistingNoteType;

  Future<nt.ChangeNotetypeInfo> prepareConversion(Int64 noteId, Int64 target);
  Future<NoteEditorContent> changeExistingNoteType({
    NoteEditorContent? original,
    required nt.ChangeNotetypeRequest mapping,
    required Int64 noteId,
    required Int64 newNotetypeId,
    required List<String> fields,
    required List<String> tags,
  });
}

abstract interface class NoteTypeManagementPort {
  bool get canManageNoteTypes;

  Future<List<NewNoteEditorNoteType>> loadNoteTypes();
  Future<void> addStockNoteType({required bool cloze});
  Future<void> addImageOcclusionNoteType();
  Future<void> removeNoteType(Int64 notetypeId);
  Future<void> restoreNoteType(Int64 notetypeId);
}

typedef CoreNoteTypeCopyTarget = ({
  String sourceName,
  Future<List<NewNoteEditorNoteType>> Function(String name) save,
});

enum CoreNoteTypeCopyError { blank, duplicate, changed, unconfirmed }

final class CoreNoteTypeCopyException implements Exception {
  const CoreNoteTypeCopyException(this.reason);
  final CoreNoteTypeCopyError reason;
}

/// Optional native capability. Existing management implementations are
/// unaffected and do not offer an unimplemented Copy action.
abstract interface class CoreNoteTypeCopyPort {
  bool canCopyCoreNoteType(Object? owner);
  Future<CoreNoteTypeCopyTarget> prepareCoreNoteTypeCopy({
    required Object? owner,
    required Int64 sourceId,
    required bool Function() isCurrentEditor,
  });
}

/// A rename receipt is separate from Copy: the source ID and draft layout
/// must remain unchanged, and the refreshed advisory is bound to that owner.
final class CoreNoteTypeRenameReceipt {
  CoreNoteTypeRenameReceipt({
    required this.id,
    required this.name,
    required List<NewNoteEditorNoteType> noteTypes,
    required this.advisory,
  }) : noteTypes = List.unmodifiable(noteTypes);
  final Int64 id;
  final String name;
  final List<NewNoteEditorNoteType> noteTypes;
  final NewNoteDuplicateCheck advisory;
}

typedef CoreNoteTypeRenameTarget = ({
  String sourceName,
  Future<CoreNoteTypeRenameReceipt> Function(String name) save,
});

enum CoreNoteTypeRenameError {
  blank,
  duplicate,
  changed,
  unsupported,
  unconfirmed,
}

final class CoreNoteTypeRenameException implements Exception {
  const CoreNoteTypeRenameException(this.reason);
  final CoreNoteTypeRenameError reason;
}

abstract interface class CoreNoteTypeRenamePort {
  bool canRenameCoreNoteType(NoteDuplicateProvenance provenance);
  Future<CoreNoteTypeRenameTarget> prepareCoreNoteTypeRename({
    required NoteDuplicateProvenance provenance,
    required String displayedName,
    required NewNoteEditorDraft? originalDraft,
    required bool Function() isCurrentEditor,
  });
}

abstract interface class MaskOwnerGuard {
  void checkMaskOwner(Object? owner);
  Future<void> discardUnusedMask(
    Object? owner,
    String name,
    PickedNoteImage image,
  );
}

abstract interface class MaskPort {
  Future<(int, Uint8List, int)> loadMaskImage(
    Int64 mid,
    Int64? nid,
    int imageIndex,
    List<String> fields,
  );
}

enum NoteEditorDraftImagePublication { staged, published, unknown }

/// Exact-name entry tracked by the editor until the draft is closed.
final class NoteEditorDraftImage {
  NoteEditorDraftImage(Iterable<int> bytes)
    : bytes = List<int>.unmodifiable(bytes);

  NoteEditorDraftImage.copy(NoteEditorDraftImage source)
    : bytes = source.bytes {
    publication = source.publication;
    publicationVersion = source.publicationVersion;
  }

  final List<int> bytes;
  String? publicationVersion;
  NoteEditorDraftImagePublication publication =
      NoteEditorDraftImagePublication.staged;
}

enum NoteEditorDraftMediaError {
  nameTaken,
  mediaGenerationChanged,
  publicationNotStarted,
  publicationUnknown,
  noteNotSaved,
}

final class NoteEditorDraftMediaException implements Exception {
  const NoteEditorDraftMediaException(this.reason);

  final NoteEditorDraftMediaError reason;
}

/// One route's exact collection and the images it exclusively staged.
final class NoteEditorDraftMedia {
  NoteEditorDraftMedia(this.owner);

  final Object owner;
  final images = <String, NoteEditorDraftImage>{};
  bool noteMayNeedFlush = false;

  bool get hasPublishedOrUnknown => images.values.any(
    (image) => image.publication != NoteEditorDraftImagePublication.staged,
  );
}

abstract interface class LocalNoteEditorDraftMediaPort {
  bool canStageNoteEditorMedia(Object? owner);

  Future<String> suggestNoteEditorDraftImage(
    NoteEditorDraftMedia media,
    PickedNoteImage image,
  );

  Future<NewNoteEditorDraft> changeNewNoteTypeWithDraftMedia({
    required NewNoteEditorDraft draft,
    required NoteEditorDraftMedia media,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  });

  Future<int> saveNewNoteWithDraftMedia({
    required NewNoteEditorDraft draft,
    required NoteEditorDraftMedia media,
    required List<String> fieldLabels,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  });

  Future<void> saveNoteWithDraftMedia({
    required Int64 noteId,
    required Int64 notetypeId,
    required NoteEditorDraftMedia media,
    required List<String> fieldLabels,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  });
}

/// One prepared mapping scoped to the draft's captured collection.
final class NoteEditorDraftConversion {
  const NoteEditorDraftConversion(this.info, this.snapshot);

  final nt.ChangeNotetypeInfo info;
  final Object snapshot;
}

abstract interface class LocalNoteEditorDraftConversionPort {
  Future<NoteEditorDraftConversion> prepareDraftMediaConversion({
    required NoteEditorDraftMedia media,
    required NoteEditorContent original,
    required Int64 noteId,
    required Int64 target,
    required bool Function() isCurrent,
  });

  Future<NoteEditorContent> convertDraftMediaNote({
    required NoteEditorDraftMedia media,
    required NoteEditorDraftConversion prepared,
    required nt.ChangeNotetypeRequest mapping,
    required Int64 noteId,
    required Int64 target,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  });
}

abstract interface class NoteEditorMediaPort {
  bool get canInsertImages;
  Future<String> addImage(
    PickedNoteImage image, {
    bool retainForImageOcclusion = false,
  });
  void discardImage(String filename);
}

/// CF_HTML offsets count UTF-8 bytes, including the metadata header.
/// Never paste SourceURL or the unselected surrounding document.
String clipboardHtmlFragment(String source) {
  if (!RegExp(r'^\uFEFF?Version:', caseSensitive: false).hasMatch(source)) {
    return source;
  }
  final header = RegExp(
    r'^(?:\uFEFF?(?:Version|StartHTML|EndHTML|StartFragment|EndFragment|StartSelection|EndSelection|SourceURL):[^\r\n]*(?:\r\n|\n|\r))+',
    caseSensitive: false,
  ).firstMatch(source)?.group(0);
  if (header == null) throw const FormatException();
  int? offset(String name) => int.tryParse(
    RegExp(
          '^$name:[ \\t]*([0-9]+)[ \\t]*\$',
          multiLine: true,
          caseSensitive: false,
        ).firstMatch(header)?.group(1) ??
        '',
  );
  final selectionHeaders = RegExp(
    r'^(?:Start|End)Selection:',
    multiLine: true,
    caseSensitive: false,
  ).allMatches(header).length;
  final start = offset('StartFragment');
  final end = offset('EndFragment');
  final bytes = utf8.encode(source);
  if (start != null &&
      end != null &&
      start >= utf8.encode(header).length &&
      start < end &&
      end <= bytes.length) {
    final selectedStart = offset('StartSelection');
    final selectedEnd = offset('EndSelection');
    if (selectionHeaders > 0) {
      if (selectionHeaders != 2 ||
          selectedStart == null ||
          selectedEnd == null ||
          selectedStart < start ||
          selectedEnd > end ||
          selectedEnd <= selectedStart) {
        throw const FormatException();
      }
      final selection = utf8.decode(bytes.sublist(selectedStart, selectedEnd));
      if (selectedStart == start && selectedEnd == end) return selection;
      // Restore enclosing element names only. Never copy text or attributes
      // outside the user's selection, even when the clipboard claims more.
      final prefix = utf8.decode(bytes.sublist(start, selectedStart));
      final context = html.parseFragment(
        clipboardHtmlContext(
          '$prefix<anki-selection-start></anki-selection-start>',
        ),
      );
      dom.Element? parent = context
          .querySelector('anki-selection-start')
          ?.parent;
      final ancestors = <String>[];
      while (parent != null && ancestors.length < 64) {
        final name = parent.localName;
        if (name != null && RegExp(r'^[a-z][a-z0-9]*$').hasMatch(name)) {
          ancestors.add('<$name>');
        }
        parent = parent.parent;
      }
      return ancestors.reversed.join() + selection;
    }
    return utf8.decode(bytes.sublist(start, end));
  }
  // Marker fallback cannot reliably delimit a separate narrow selection.
  if (selectionHeaders != 0) throw const FormatException();
  const open = '<!--StartFragment-->';
  const close = '<!--EndFragment-->';
  final first = source.indexOf(open);
  final last = source.indexOf(close);
  if (first < 0 || last <= first + open.length) throw const FormatException();
  return source.substring(first + open.length, last);
}

/// A Windows selection can exclude its enclosing table. Parsing a row
/// in a div context would discard its cells and concatenate their text.
String clipboardHtmlContext(String fragment) {
  var start = 0;
  while (start < fragment.length) {
    if (fragment.startsWith('<!--', start)) {
      final end = fragment.indexOf('-->', start + 4);
      if (end < 0) throw const FormatException();
      start = end + 3;
    } else if (fragment[start].trim().isEmpty) {
      start++;
    } else {
      break;
    }
  }
  final first = RegExp(
    r'<([a-z]+)\b',
    caseSensitive: false,
  ).matchAsPrefix(fragment, start)?.group(1)?.toLowerCase();
  return switch (first) {
    'td' || 'th' => '<table><tbody><tr>$fragment</tr></tbody></table>',
    'tr' => '<table><tbody>$fragment</tbody></table>',
    'thead' || 'tbody' || 'tfoot' || 'caption' => '<table>$fragment</table>',
    _ => fragment,
  };
}

Future<String?> _readHtml() => Pasteboard.html;

/// Shared, responsive editor for an existing note's fields and tags.
final class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    required this.port,
    this.noteId,
    this.resolveNoteId,
    this.openTags = false,
    this.onCancel,
    this.imagePicker = const PlatformNoteEditorImagePicker(),
    this.readHtml = _readHtml,
    super.key,
  }) : assert(noteId != null || resolveNoteId != null),
       seed = null,
       seedDraftMedia = null,
       _isNewNote = false;

  const NoteEditorScreen.newNote({
    required NewNoteEditorPort newNotePort,
    this.seed,
    this.seedDraftMedia,
    this.onCancel,
    this.imagePicker = const PlatformNoteEditorImagePicker(),
    this.readHtml = _readHtml,
    super.key,
  }) : noteId = null,
       resolveNoteId = null,
       openTags = false,
       port = newNotePort,
       _isNewNote = true;

  final Int64? noteId;
  final bool openTags;
  final Future<Int64> Function()? resolveNoteId;
  final NoteEditorPort port;
  final NoteEditorContent? seed;
  final NoteEditorDraftMedia? seedDraftMedia;
  final bool _isNewNote;
  final VoidCallback? onCancel;
  final NoteEditorImagePicker imagePicker;
  final Future<String?> Function() readHtml;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

final class _NoteEditorScreenState extends State<NoteEditorScreen> {
  NoteEditorContent? _content;
  List<TextEditingController> _fields = [];
  List<String> _tags = [];
  bool _loading = true;
  bool _saving = false;
  int _conversionRevision = 0;
  bool _changingType = false;
  bool _copyTypeRequiresReopen = false;
  DialogRoute<List<NewNoteEditorNoteType>>? _copyDialog;
  DialogRoute<CoreNoteTypeRenameReceipt>? _renameDialog;
  bool _renameTypeRequiresReopen = false;

  void _invalidateRenameDialog() {
    final route = _renameDialog;
    _renameDialog = null;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = route.navigator;
      if (navigator != null && navigator.mounted && route.isActive) {
        navigator.removeRoute(route);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  NoteDuplicateProvenance? get _renameProvenance {
    final content = _content;
    final provenance = content?.duplicateProvenance;
    if (content == null ||
        provenance == null ||
        !provenance.isCurrent() ||
        provenance.isImageOcclusion ||
        !identical(provenance.owner, _currentNoteTypeOwner) ||
        provenance.notetypeId != _currentNoteTypeId ||
        !listEquals(provenance.labels, content.labels) ||
        provenance.isCloze != content.isCloze) {
      return null;
    }
    final draft = _newNoteDraft;
    if (draft != null &&
        (draft.duplicateCheck?.provenance.matches(provenance) != true ||
            draft.content.duplicateProvenance?.matches(provenance) != true)) {
      return null;
    }
    return provenance;
  }

  String? get _renameDisplayedName {
    final id = _currentNoteTypeId;
    final types = _newNoteDraft?.noteTypes ?? _content?.noteTypes ?? const [];
    final matches = types.where((type) => type.id == id).toList();
    return matches.length == 1 ? matches.single.name : null;
  }

  void _invalidateCopyDialog() {
    final route = _copyDialog;
    _copyDialog = null;
    if (route == null) return;
    // Lifecycle invalidation may run during build or Navigator disposal.
    // Clear ownership immediately; remove only the captured route after frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = route.navigator;
      if (navigator != null && navigator.mounted && route.isActive) {
        navigator.removeRoute(route);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Object? get _currentNoteTypeOwner => _newNoteDraft?.owner ?? _content?.owner;
  Int64? get _currentNoteTypeId =>
      _newNoteDraft?.notetypeId ?? _content?.notetypeId;
  int _noteTypeSelectionRevision = 0;
  int _fieldInputRefreshGeneration = 0;
  bool _committedRetryPending = false;
  bool _ordinarySaveRequiresReopen = false;
  _OrdinaryNoteSaveRouteWitness? _ordinarySaveWitness;
  bool _committedMediaReviewRequired = false;
  bool _allowPendingRecoveryExit = false;
  bool _pendingRecoveryDialogOpen = false;
  bool _insertingImage = false;
  // Returned names may already belong to another note. Never delete by name.
  final _uploadedMedia = <String>{};
  final Set<String> _stagedImageNames = {};
  PendingMaskImage? _pendingMask;
  String? _loadError;
  String? _saveError;
  Int64? _resolvedNoteId;
  NewNoteEditorDraft? _newNoteDraft;
  NoteEditorDraftMedia? _draftMedia;

  List<String>? _exitBaselineFields;
  List<String>? _exitBaselineTags;
  bool _dirtyAcrossNewType = false;
  bool _lastOrdinaryDirty = false;
  DialogRoute<bool>? _discardDialog;
  Object? _ordinaryExitOperation;
  Object? _ordinaryExitPermit;
  ({
    int generation,
    NoteEditorPort port,
    NoteEditorContent? content,
    List<TextEditingController> fields,
    NoteEditorDraftMedia? media,
  })?
  _localOnlyExit;

  bool _actualOwnerValid(NoteEditorPort port, Object? owner) {
    try {
      if (port is MaskOwnerGuard) {
        (port as MaskOwnerGuard).checkMaskOwner(owner);
      }
      return true;
    } on Object {
      return false;
    }
  }

  bool _isCapturedLocalOnlyExit(NoteEditorPort port) {
    final exit = _localOnlyExit;
    return exit != null &&
        exit.generation == _generation &&
        identical(exit.port, port) &&
        identical(exit.content, _content) &&
        identical(exit.fields, _fields) &&
        identical(exit.media, _draftMedia);
  }

  void _releaseStaleLocalDraft() {
    // The physical collection is no longer owned by this draft. Discard
    // only memory held by this editor; never run an old cleanup closure or
    // pass a staged filename to the current collection's media port.
    _maskCleanup.clear();
    _stagedImageNames.clear();
    _uploadedMedia.clear();
    _pendingMask = null;
    _draftMedia = null;
  }

  bool get _ordinaryEditor =>
      _content != null && !_content!.isImageOcclusion && _pendingMask == null;

  bool get _actualExistingMediaSave =>
      _draftImagesBlockConversion ||
      _draftMedia?.hasPublishedOrUnknown == true ||
      _draftMedia?.noteMayNeedFlush == true;

  bool get _requiresOrdinaryNoteReceipt =>
      !widget._isNewNote && _ordinaryEditor &&
      widget.port is NoteEditorOrdinarySavePort &&
      (widget.port as NoteEditorOrdinarySavePort).requiresOrdinaryNoteSaveReceipt &&
      !_actualExistingMediaSave;

  bool get _ordinaryNoteSaveUnavailable =>
      _requiresOrdinaryNoteReceipt && _content?.ordinarySave == null;

  bool get _ordinaryDirty =>
      _ordinaryEditor &&
      (_dirtyAcrossNewType ||
          (_exitBaselineFields != null &&
              !listEquals(_exitBaselineFields, [
                for (final field in _fields) field.text,
              ])) ||
          (_exitBaselineTags != null &&
              !listEquals(_exitBaselineTags, _tags)) ||
          _draftMedia?.images.isNotEmpty == true ||
          _uploadedMedia.isNotEmpty ||
          _stagedImageNames.isNotEmpty);

  void _setExitBaseline({
    List<String>? fields,
    List<String>? tags,
    bool preserveDirty = false,
  }) {
    _exitBaselineFields = List.unmodifiable(
      fields ?? [for (final field in _fields) field.text],
    );
    _exitBaselineTags = List.unmodifiable(tags ?? _tags);
    _dirtyAcrossNewType = preserveDirty;
    _lastOrdinaryDirty = _ordinaryDirty;
  }

  void _dirtyFieldChanged() {
    final dirty = _ordinaryDirty;
    if (mounted && dirty != _lastOrdinaryDirty) {
      setState(() => _lastOrdinaryDirty = dirty);
    }
  }

  void _bindDirtyFields() {
    for (final field in _fields) {
      field.addListener(_dirtyFieldChanged);
    }
    _lastOrdinaryDirty = _ordinaryDirty;
  }

  void _invalidateOrdinaryExit() {
    final route = _discardDialog;
    _discardDialog = null;
    _ordinaryExitOperation = null;
    _ordinaryExitPermit = null;
    _localOnlyExit = null;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = route.navigator;
      if (nav != null && nav.mounted && route.isActive) nav.removeRoute(route);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Timer? _duplicateTimer;
  StreamSubscription<Object>? _duplicateOwnerChanges;
  int _duplicateRevision = 0;
  bool _duplicateRunning = false;
  bool _duplicateQueued = false;
  List<String>? _duplicateLastFields;
  bool _duplicateLastComposing = false;
  NoteFieldsCheckStatus? _duplicateStatus;
  bool _duplicateUnavailable = false;

  bool _duplicateEligible(NewNoteEditorDraft? draft) {
    final content = _content;
    if (!mounted ||
        !widget._isNewNote ||
        draft == null ||
        content == null ||
        draft.duplicateCheck?.isCurrent() != true ||
        _loading ||
        _saving ||
        _changingType ||
        _insertingImage ||
        _committedRetryPending ||
        _committedMediaReviewRequired ||
        _pendingMask != null ||
        _draftMedia != null ||
        draft.pendingImageOcclusionCreation != null ||
        (draft.note != null && draft.note!.id != Int64.ZERO) ||
        (draft.coreNote != null && draft.coreNote!.id != Int64.ZERO) ||
        content.isImageOcclusion ||
        draft.content.isImageOcclusion ||
        content.isCloze != draft.content.isCloze ||
        (content.owner != null && !identical(content.owner, draft.owner)) ||
        (content.notetypeId != null &&
            content.notetypeId != draft.notetypeId) ||
        content.labels.isEmpty ||
        _fields.length != content.labels.length ||
        !listEquals(draft.content.labels, content.labels)) {
      return false;
    }
    final provenance = content.duplicateProvenance;
    final draftProvenance = draft.content.duplicateProvenance;
    final admitted = draft.duplicateCheck!.provenance;
    if (provenance == null ||
        draftProvenance == null ||
        admitted.notetypeId != draft.notetypeId ||
        admitted.isCloze != draft.content.isCloze ||
        !identical(admitted.owner, draft.owner) ||
        !provenance.matches(admitted) ||
        !draftProvenance.matches(admitted) ||
        !listEquals(provenance.labels, content.labels)) {
      return false;
    }
    final ids = provenance.fieldIds;
    return ids.length == content.labels.length &&
        ids.every((id) => id != Int64.ZERO) &&
        ids.toSet().length == ids.length;
  }

  bool _duplicateComposing() => _fields.any(
    (field) =>
        field.value.composing.isValid && !field.value.composing.isCollapsed,
  );

  void _clearDuplicateStatus() {
    if (_duplicateStatus == null && !_duplicateUnavailable) return;
    if (mounted) {
      setState(() {
        _duplicateStatus = null;
        _duplicateUnavailable = false;
      });
    } else {
      _duplicateStatus = null;
      _duplicateUnavailable = false;
    }
  }

  void _invalidateDuplicateCheck({bool repaint = true}) {
    _duplicateRevision++;
    _duplicateTimer?.cancel();
    _duplicateTimer = null;
    _duplicateQueued = false;
    _duplicateLastFields = null;
    if (repaint) {
      _clearDuplicateStatus();
    } else {
      _duplicateStatus = null;
      _duplicateUnavailable = false;
    }
  }

  void _unbindDuplicateCheck() {
    _invalidateDuplicateCheck(repaint: false);
    final subscription = _duplicateOwnerChanges;
    _duplicateOwnerChanges = null;
    if (subscription != null) unawaited(subscription.cancel());
    for (final field in _fields) {
      field.removeListener(_duplicateFieldsChanged);
    }
  }

  void _bindDuplicateCheck() {
    final access = _newNoteDraft?.duplicateCheck;
    if (access == null || !widget._isNewNote) return;
    _duplicateOwnerChanges = access.changes.listen((_) {
      if (mounted &&
          identical(_newNoteDraft?.duplicateCheck, access) &&
          !access.isCurrent()) {
        _invalidateDuplicateCheck();
      }
    });
    for (final field in _fields) {
      field.addListener(_duplicateFieldsChanged);
    }
    _duplicateFieldsChanged(force: true);
  }

  void _duplicateFieldsChanged({bool force = false}) {
    if (_newNoteDraft?.duplicateCheck == null) return;
    final values = [for (final field in _fields) field.text];
    final composing = _duplicateComposing();
    if (!force &&
        listEquals(_duplicateLastFields, values) &&
        composing == _duplicateLastComposing) {
      return;
    }
    _invalidateDuplicateCheck();
    _duplicateLastFields = values;
    _duplicateLastComposing = composing;
    if (!_duplicateEligible(_newNoteDraft) ||
        composing ||
        values.isEmpty ||
        values.first.isEmpty) {
      return;
    }
    _duplicateTimer = Timer(const Duration(milliseconds: 300), () {
      _duplicateTimer = null;
      if (_duplicateRunning) {
        _duplicateQueued = true;
      } else {
        unawaited(_runDuplicateCheck());
      }
    });
  }

  Future<void> _runDuplicateCheck() async {
    final draft = _newNoteDraft;
    final access = draft?.duplicateCheck;
    if (draft == null ||
        access == null ||
        !_duplicateEligible(draft) ||
        _duplicateComposing()) {
      return;
    }
    final revision = _duplicateRevision;
    final generation = _generation;
    final port = widget.port;
    final controllers = _fields;
    final values = List<String>.unmodifiable(
      controllers.map((field) => field.text),
    );
    if (values.isEmpty || values.first.isEmpty) return;
    final route = ModalRoute.of(context);
    if (route?.isCurrent == false) return;
    bool current() =>
        _duplicateEligible(draft) &&
        identical(draft, _newNoteDraft) &&
        identical(port, widget.port) &&
        identical(controllers, _fields) &&
        revision == _duplicateRevision &&
        generation == _generation &&
        !_duplicateComposing() &&
        listEquals(values, _fields.map((field) => field.text).toList()) &&
        identical(route, ModalRoute.of(context)) &&
        (route == null || route.isCurrent);

    _duplicateRunning = true;
    try {
      final result = await access.check(values);
      if (!current()) return;
      setState(() {
        _duplicateStatus = result;
        _duplicateUnavailable =
            result == null || result == NoteFieldsCheckStatus.unrecognized;
      });
    } catch (_) {
      if (current()) {
        setState(() {
          _duplicateStatus = null;
          _duplicateUnavailable = true;
        });
      }
    } finally {
      _duplicateRunning = false;
      if (mounted && _duplicateQueued) {
        _duplicateQueued = false;
        _duplicateFieldsChanged(force: true);
      }
    }
  }

  Widget? _duplicateMessage() {
    if (!_duplicateEligible(_newNoteDraft) || _duplicateComposing()) {
      return null;
    }
    final duplicate = _duplicateStatus == NoteFieldsCheckStatus.duplicate;
    if (!duplicate && !_duplicateUnavailable) return null;
    // Translation is deferred; the warning never changes save validation.
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          duplicate
              ? 'A note of this type has the same first field. You can still save.'
              : 'Duplicate check unavailable. You can still save.',
          key: ValueKey(
            duplicate
                ? 'note-editor-duplicate-warning'
                : 'note-editor-duplicate-unavailable',
          ),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: duplicate
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  LocalNoteEditorDraftMediaPort? get _draftMediaPort =>
      widget.port is LocalNoteEditorDraftMediaPort
      ? widget.port as LocalNoteEditorDraftMediaPort
      : null;

  Set<String> _imageReferences(Iterable<String> fields) {
    final owner = _draftMedia?.owner;
    final normalizeText =
        owner is CollectionSqliteStorage &&
        _draftMediaPort?.canStageNoteEditorMedia(owner) == true &&
        owner.editorNormalizesNoteText;
    return noteEditorDraftImageReferences(fields, normalizeText: normalizeText);
  }

  bool get _draftImagesBlockConversion {
    final media = _draftMedia;
    if (media == null) return false;
    return _imageReferences(_fields.map((field) => field.text))
        .any(media.images.containsKey);
  }

  bool get _canLeaveCommittedRecovery =>
      _committedRetryPending &&
      widget._isNewNote &&
      (_newNoteDraft?.pendingImageOcclusionCreation != null ||
          _draftMedia?.hasPublishedOrUnknown == true);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ordinarySaveWitness?.dependencyChanged(
      ModalRoute.of(context), ModalRoute.isCurrentOf(context),
    );
  }

  @override
  void didUpdateWidget(covariant NoteEditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.noteId != widget.noteId ||
        oldWidget.resolveNoteId != widget.resolveNoteId ||
        oldWidget.port != widget.port ||
        oldWidget._isNewNote != widget._isNewNote) {
      final localOnly = _isCapturedLocalOnlyExit(oldWidget.port);
      _invalidateOrdinaryExit();
      _exitBaselineFields = null;
      _exitBaselineTags = null;
      _dirtyAcrossNewType = false;
      _maskFloor = 0;
      _saving = false;
      _changingType = false;
      _copyTypeRequiresReopen = false;
      _renameTypeRequiresReopen = false;
      _newNoteDraft = null;
      if (localOnly) {
        _releaseStaleLocalDraft();
      } else {
        _discardStagedImages();
      }
      _draftMedia = null;
      _disposeFields();
      _load();
    }
  }

  @override
  void dispose() {
    _ordinarySaveWitness?.dispose();
    _ordinarySaveWitness = null;
    final localOnly = _isCapturedLocalOnlyExit(widget.port);
    _invalidateOrdinaryExit();
    _invalidateCopyDialog();
    _invalidateRenameDialog();
    if (localOnly) {
      _releaseStaleLocalDraft();
    } else {
      _discardStagedImages();
    }
    _draftMedia = null;
    _disposeFields();
    super.dispose();
  }

  final _maskCleanup = <String, Future<void> Function()>{};
  Future<void> _cleanupQueue = Future<void>.value();

  void _queueCleanup(Future<void> Function() cleanup) {
    // Each trash move changes the version checked by the next report.
    _cleanupQueue = _cleanupQueue.then((_) => cleanup());
  }

  void _discardStagedImages({List<String>? saved, bool endDraft = true}) {
    for (final entry in _maskCleanup.entries) {
      if (saved == null || !saved.contains(noteEditorImageMarkup(entry.key))) {
        _queueCleanup(entry.value);
      }
    }
    _maskCleanup.clear();
    _pendingMask = null;
    if (widget.port is NoteEditorMediaPort) {
      final mediaPort = widget.port as NoteEditorMediaPort;
      for (final filename in _stagedImageNames) {
        mediaPort.discardImage(filename);
      }
    }
    _stagedImageNames.clear();
    if (endDraft) _uploadedMedia.clear();
  }

  final _fieldFocus = <int, FocusNode>{};
  FocusNode _focusFor(int index) => _fieldFocus.putIfAbsent(index, () {
    final node = FocusNode();
    node.addListener(() {
      if (mounted && node.hasFocus && _lastField != index) {
        setState(() => _lastField = index);
      }
    });
    return node;
  });
  int _lastField = 0;
  bool _seedConsumed = false;
  final _undoCase = <int, (TextEditingValue, String, bool)>{};
  void _disposeFields() {
    _unbindDuplicateCheck();
    _pendingMask = null;
    _maskFloor = 0;
    for (final node in _fieldFocus.values) {
      node.dispose();
    }
    _fieldFocus.clear();
    _lastField = 0;
    _undoCase.clear();
    _clozeMenuTarget = null;
    for (final field in _fields) {
      field.removeListener(_dirtyFieldChanged);
      field.dispose();
    }
    _fields = [];
  }

  bool _toolbar = false;
  int _generation = 0;
  Future<void> _load({
    NewNoteEditorDraft? previous,
    List<String>? saved,
  }) async {
    _invalidateOrdinaryExit();
    _invalidateCopyDialog();
    _invalidateRenameDialog();
    _invalidateDuplicateCheck();
    _ordinarySaveWitness?.dispose();
    _ordinarySaveWitness = null;
    final generation = ++_generation;
    _draftMedia = null;
    setState(() {
      _insertingImage = false;
      _loading = true;
      _loadError = null;
      _saveError = null;
      _committedRetryPending = false;
      _ordinarySaveRequiresReopen = false;
      _committedMediaReviewRequired = false;
    });
    try {
      late final NoteEditorContent content;
      NoteEditorContent? seedBaseline;
      if (widget._isNewNote) {
        final port = widget.port as NewNoteEditorPort;
        final seed = _seedConsumed ? null : widget.seed;
        final draft = seed?.notetypeId != null && port is DuplicateDraftPort
            ? await (port as DuplicateDraftPort).duplicateDraft(
                seed!.notetypeId!,
              )
            : await port.loadNewNote();
        if (!mounted || generation != _generation) return;
        if (seed != null) {
          if (seed.owner != null && !identical(seed.owner, draft.owner)) {
            throw StateError("Duplicate collection changed");
          }
          if (seed.notetypeId != null && seed.notetypeId != draft.notetypeId) {
            throw StateError('Missing source type');
          }
          if (!listEquals(seed.labels, draft.content.labels)) {
            throw StateError('Note type changed');
          }
          final oldFields = seed.fieldStructure;
          final newFields = draft.content.fieldStructure;
          if ((oldFields != null || newFields != null) &&
              (oldFields == null || newFields == null ||
                  !oldFields.isCurrent || !oldFields.sameSourceAs(newFields))) {
            throw StateError('The duplicate field identities changed.');
          }
          final media = widget.seedDraftMedia;
          if (media != null) {
            if (!identical(media.owner, draft.owner) ||
                _draftMediaPort?.canStageNoteEditorMedia(draft.owner) != true) {
              throw StateError('Duplicate media collection changed.');
            }
            _draftMedia = media;
          }
          _seedConsumed = true;
          seedBaseline = draft.content;
        }
        _newNoteDraft = draft;
        content = seed ?? draft.content;
      } else {
        final noteId = widget.noteId ?? await widget.resolveNoteId!();
        final port = widget.port;
        final Object ordinaryCandidate = port;
        final ordinary = ordinaryCandidate is NoteEditorOrdinarySavePort
            ? ordinaryCandidate
            : null;
        content = ordinary != null && ordinary.requiresOrdinaryNoteSaveReceipt
            ? await ordinary.loadOrdinaryNote(noteId)
            : await port.loadNote(noteId);
        if (!mounted || generation != _generation) return;
        _resolvedNoteId = noteId;
      }
      if (!mounted) return;
      _disposeFields();
      _content = content;
      _fields = [
        for (final value in content.values) TextEditingController(text: value),
      ];
      final next = _newNoteDraft;
      if (previous != null &&
          next != null &&
          saved != null &&
          identical(next.owner, previous.owner) &&
          next.notetypeId == previous.notetypeId &&
          next.deckId == previous.deckId &&
          !content.isImageOcclusion &&
          !previous.content.isImageOcclusion &&
          listEquals(content.labels, previous.content.labels) &&
          ((content.fieldStructure == null && previous.content.fieldStructure == null) ||
              (content.fieldStructure != null && previous.content.fieldStructure != null &&
                  content.fieldStructure!.sameSourceAs(previous.content.fieldStructure!)))) {
        for (final index in next.stickyFields.intersection(
          previous.stickyFields,
        )) {
          if (index >= 0 &&
              index < saved.length &&
              index < _fields.length &&
              _fields[index].text.isEmpty) {
            _fields[index].text = saved[index];
          }
        }
      }
      _tags = List.of(content.tags);
      final seedMeaningful =
          seedBaseline != null &&
          (content.values.any((v) => v.isNotEmpty) ||
              content.tags.isNotEmpty ||
              _draftMedia?.images.isNotEmpty == true);
      _setExitBaseline(
        fields: seedMeaningful ? seedBaseline.values : null,
        tags: seedMeaningful ? seedBaseline.tags : null,
        preserveDirty:
            seedMeaningful &&
            listEquals(seedBaseline.values, content.values) &&
            listEquals(seedBaseline.tags, content.tags),
      );
      _bindDirtyFields();
      setState(() => _loading = false);
      _bindDuplicateCheck();
      if (widget.openTags) await _editTags();
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _content = null;
        _loadError = AppLocalizations.of(context)!.noteEditorLoadError;
        _loading = false;
      });
    }
  }

  List<Locale>? _fieldInputHint(int index) {
    final content = _content!;
    if (content.isImageOcclusion || _pendingMask?.index == index) return null;
    final locale = content.fieldInputLocales?[index];
    return locale == null ? null : [locale];
  }

  void _duplicate() {
    final source = _content!;
    final seed = NoteEditorContent(
      owner: source.owner,
      labels: source.labels,
      values: [for (final f in _fields) f.text],
      fieldInputLocales: source.fieldInputLocales,
      fieldInputIds: source.fieldInputIds,
      fieldInputLifecycle: source.fieldInputLifecycle,
      duplicateProvenance: source.duplicateProvenance,
      fieldStructure: source.fieldStructure,
      tags: _tags,
      availableTags: source.availableTags,
      notetypeId: source.notetypeId,
      isCloze: source.isCloze,
      isImageOcclusion: source.isImageOcclusion,
      imageFieldIndex: source.imageFieldIndex,
      noteTypes: source.noteTypes,
    );
    final media = _draftMedia;
    final copied = media == null ? null : NoteEditorDraftMedia(media.owner);
    if (media != null && copied != null) {
      for (final name in _imageReferences(seed.values)) {
        final image = media.images[name];
        if (image != null) {
          copied.images[name] = NoteEditorDraftImage.copy(image);
        }
      }
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorScreen.newNote(
          newNotePort: widget.port as NewNoteEditorPort,
          seed: seed,
          seedDraftMedia: copied?.images.isNotEmpty == true ? copied : null,
          imagePicker: copied == null
              ? const PlatformNoteEditorImagePicker()
              : widget.imagePicker,
        ),
      ),
    );
  }

  static final _protectedMarkup = RegExp(
    r'\\\(.*?\\\)|\\\[.*?\\\]|<!--.*?-->|\[(latex|\${1,2})\].*?\[/\1\]|\{\{c\d+::image-occlusion:.*?\}\}|'
    r'\[sound:[^\]]*\]|&#(?:x[0-9a-f]+|[0-9]+);?|&\w+;|\{\{c\d+::',
    caseSensitive: false,
    dotAll: true,
  );

  Future<void> _pasteHtml() async {
    final index = _lastField;
    final field = _fields[index];
    final before = field.value;
    final generation = _generation;
    if (before.composing.isValid || _content!.isImageOcclusion) return;
    bool current() =>
        mounted &&
        generation == _generation &&
        !_saving &&
        !_loading &&
        !_changingType &&
        !_insertingImage &&
        !_committedRetryPending &&
        index == _lastField &&
        index < _fields.length &&
        identical(field, _fields[index]) &&
        before == field.value;
    try {
      // Some Flutter hosts expose only text/plain. On those hosts the user
      // can copy HTML source explicitly. Never read on focus or route entry.
      String? source;
      try {
        source = await widget.readHtml();
        if (source?.isEmpty == true) source = null;
      } on Object {
        // Unsupported MIME request. Use the shared source-text fallback.
      }
      if (!mounted || !current()) return;
      final fromPlainText = source == null;
      if (source == null) {
        source = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
        // Never silently downgrade the explicit HTML action to plain paste.
        if (source == null ||
            source.length > 1024 * 1024 ||
            !source.contains(RegExp(r'<[a-zA-Z][^<>]*>'))) {
          throw const FormatException();
        }
      }
      if (!mounted || !current()) return;
      if (source.isEmpty ||
          source.length > 1024 * 1024 ||
          utf8.encode(source).length > 1024 * 1024) {
        throw const FormatException();
      }
      final fragment = html.parseFragment(
        clipboardHtmlContext(clipboardHtmlFragment(source)),
      );
      final out = StringBuffer();
      var usable = false;
      var hasMarkup = false;
      void append(dom.Node node, int depth) {
        if (depth > 64) throw const FormatException();
        if (node is dom.Text) {
          if (node.data.trim().isNotEmpty) usable = true;
          out.write(
            const HtmlEscape(HtmlEscapeMode.element).convert(node.data),
          );
        } else if (node is dom.Element) {
          final tag = node.localName;
          if (const {
            'style',
            'script',
            'iframe',
            'object',
            'svg',
            'template',
          }.contains(tag)) {
            return;
          }
          if (tag == 'br') {
            hasMarkup = true;
            usable = true;
            out.write('<br>');
            return;
          }
          if (tag == 'img') {
            hasMarkup = true;
            final name = Uri.decodeComponent(node.attributes['src'] ?? '');
            if (name.isEmpty || RegExp(r'[:/\\%?#]').hasMatch(name)) {
              throw const FormatException();
            }
            usable = true;
            out.write(noteEditorImageMarkup(name));
            return;
          }
          final keep = const {
            'b',
            'strong',
            'em',
            'i',
            's',
            'u',
            'sub',
            'sup',
            'p',
            'div',
            'ul',
            'ol',
            'li',
            'code',
            'pre',
            'h1',
            'h2',
            'h3',
            'h4',
            'h5',
            'h6',
            'blockquote',
            'section',
            'article',
            'header',
            'footer',
            'main',
            'address',
            'aside',
            'dl',
            'dt',
            'dd',
            'figure',
            'figcaption',
            'table',
            'thead',
            'tbody',
            'tfoot',
            'tr',
            'th',
            'td',
            'caption',
          }.contains(tag);
          if (keep) {
            hasMarkup = true;
            out.write('<$tag>');
          } else if (fromPlainText && tag != 'span' && tag != 'a') {
            throw const FormatException();
          }
          for (final child in node.nodes) {
            append(child, depth + 1);
          }
          if (keep) out.write('</$tag>');
        }
      }

      for (final node in fragment.nodes) {
        append(node, 0);
      }
      final markup = out.toString();
      if (!usable || markup.isEmpty || (fromPlainText && !hasMarkup)) {
        throw const FormatException();
      }
      // Restrict replacement to a single source-text run or the entire
      // field. A selection crossing tag boundaries can unbalance the HTML.
      final selection = before.selection;
      if (selection.isValid &&
          !(selection.start == 0 && selection.end == before.text.length)) {
        final text = before.text;
        final unsafe =
            _protectedMarkup
                .allMatches(text)
                .any(
                  (match) =>
                      match.start < selection.end &&
                      match.end > selection.start,
                ) ||
            RegExp(r'::|\{\{|\}\}')
                .allMatches(text)
                .any(
                  (match) =>
                      match.start < selection.end &&
                      match.end > selection.start,
                ) ||
            selection.textInside(text).contains(RegExp('[<>]')) ||
            RegExp(
                  r'''<!--[\s\S]*?(?:-->|$)|<(?:[^"'<>]|"[^"]*"|'[^']*')*>|\[sound:[^\]]*\]|&[#a-zA-Z0-9]+;''',
                  caseSensitive: false,
                )
                .allMatches(text)
                .any(
                  (match) =>
                      match.start < selection.end &&
                      match.end > selection.start,
                );
        if (unsafe) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.editSelect)),
          );
          return;
        }
      }
      final next = insertNoteEditorMarkup(before, markup);
      setState(() {
        _undoCase[index] = (before, next.text, true);
        field.value = next;
      });
      _focusFor(index).requestFocus();
    } on Object {
      if (!mounted || !current()) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.htmlPasteFailed)),
      );
    }
  }

  bool get _canInsertCloze =>
      _content?.isCloze == true &&
      _content?.isImageOcclusion == false &&
      _fields.isNotEmpty;

  // Explicit English fallbacks until translation work resumes.
  static const _clozeNewLabel = 'Cloze deletion (new card)';
  static const _clozeSameLabel = 'Cloze deletion (same card)';
  ({int generation, int index, TextEditingController field})? _clozeMenuTarget;

  // Track balanced complete cloze spans without using a regex to infer nesting.
  // Unknown double-brace structures and malformed IDs are rejected rather
  // than guessed; wrapping an existing cloze is deliberately not supported.
  static List<TextRange>? _clozeSpans(String text) {
    final spans = <TextRange>[];
    final stack = <int>[];
    final opener = RegExp(r'\{\{c([0-9]+)::');
    // A double brace inside protected math/media/HTML is ambiguous to a cloze
    // scanner. Reject the field rather than treating it as a closing cloze.
    final tokens = RegExp(r'\{\{|\}\}').allMatches(text).toList();
    for (final match in _protectedMarkup.allMatches(text)) {
      final value = match[0]!;
      if (opener.matchAsPrefix(value)?.end == value.length) continue;
      if (tokens.any(
        (token) => token.start < match.end && token.end > match.start,
      )) {
        return null;
      }
    }
    if (tokens.isNotEmpty && text.contains('<')) {
      final document = html.parseFragment(text, generateSpans: true);
      final nodes = <dom.Node>[document];
      final textSpans = <TextRange>[];
      while (nodes.isNotEmpty) {
        final node = nodes.removeLast();
        if (node is dom.Element && _clozeRawElements.contains(node.localName)) {
          continue;
        }
        final span = node.sourceSpan;
        if (node is dom.Text && span != null) {
          textSpans.add(
            TextRange(start: span.start.offset, end: span.end.offset),
          );
        }
        nodes.addAll(node.nodes);
      }
      if (tokens.any(
        (token) => !textSpans.any(
          (span) => span.start <= token.start && token.end <= span.end,
        ),
      )) {
        return null;
      }
    }
    var index = 0;
    while (index < text.length) {
      if (text.startsWith('{{', index)) {
        final match = opener.matchAsPrefix(text, index);
        final id = match == null ? null : int.tryParse(match.group(1)!);
        if (match == null || id == null || id < 1 || id > 0x7fffffff) {
          return null;
        }
        stack.add(index);
        index = match.end;
      } else if (text.startsWith('}}', index)) {
        if (stack.isEmpty) return null;
        spans.add(TextRange(start: stack.removeLast(), end: index + 2));
        index += 2;
      } else {
        index++;
      }
    }
    return stack.isEmpty ? spans : null;
  }

  static const _clozeRawElements = {
    'script',
    'style',
    'textarea',
    'title',
    'xmp',
    'iframe',
    'noembed',
    'noframes',
    'svg',
    'math',
    'plaintext',
    'option',
    'select',
    'template',
  };

  static bool _splitsSurrogate(String text, int offset) {
    if (offset <= 0 || offset >= text.length) return false;
    final previous = text.codeUnitAt(offset - 1);
    final next = text.codeUnitAt(offset);
    return previous >= 0xd800 &&
        previous <= 0xdbff &&
        next >= 0xdc00 &&
        next <= 0xdfff;
  }

  bool _safeClozeSelection(TextEditingValue before, List<TextRange> clozes) {
    final text = before.text;
    final selection = before.selection;
    if (before.composing.isValid ||
        !selection.isValid ||
        selection.start < 0 ||
        selection.end > text.length ||
        _splitsSurrogate(text, selection.start) ||
        _splitsSurrogate(text, selection.end)) {
      return false;
    }
    bool overlaps(int start, int end) => selection.isCollapsed
        ? start < selection.start && selection.start < end
        : start < selection.end && end > selection.start;
    if (clozes.any((span) => overlaps(span.start, span.end))) return false;
    final protected = _protectedMarkup.allMatches(text).toList();
    if (protected.any((span) => overlaps(span.start, span.end))) return false;
    // Reject unfinished protected math/media/comment markers, not just
    // complete spans matched by the existing formatting guard.
    final markers = RegExp(
      r'\\[\(\)\[\]]|\[/?(?:latex|\$\$?)\]|\[sound:|<!--|-->',
      caseSensitive: false,
    );
    for (final marker in markers.allMatches(text)) {
      if (!protected.any(
        (span) => span.start <= marker.start && span.end >= marker.end,
      )) {
        return false;
      }
    }
    for (final ref in RegExp(r'&[a-zA-Z][a-zA-Z0-9]{0,31}').allMatches(text)) {
      if (overlaps(ref.start, ref.end) &&
          html.parseFragment(ref[0]!).text != ref[0]) {
        return false;
      }
    }
    // Reject selected literal braces and hint separators, not just pairs.
    if (RegExp(r'::|[{}]')
        .allMatches(text)
        .any((span) => overlaps(span.start, span.end))) {
      return false;
    }
    // A lone brace adjacent to the insertion can join a new delimiter.
    // A known existing opener/closer may be adjacent only if post-validation
    // below confirms both the old and new spans exactly.
    bool hasUnownedBrace(int offset) {
      if (offset < 0 || offset >= text.length) return false;
      final unit = text.codeUnitAt(offset);
      if (unit != 0x7b && unit != 0x7d) return false;
      return !clozes.any(
        (span) =>
            (span.start <= offset && offset < span.start + 2) ||
            (span.end - 2 <= offset && offset < span.end),
      );
    }

    if (hasUnownedBrace(selection.start - 1) ||
        hasUnownedBrace(selection.end)) {
      return false;
    }
    if (selection.textInside(text).contains(RegExp('[<>]'))) return false;
    if (!text.contains('<')) return true;
    // As in formatting, require a single real source text node. Do not edit
    // attributes, tags, raw-text elements, or nodes in math/SVG.
    final document = html.parseFragment(text, generateSpans: true);
    final pending = <dom.Node>[document];
    while (pending.isNotEmpty) {
      final node = pending.removeLast();
      if (node is dom.Element && _clozeRawElements.contains(node.localName)) {
        continue;
      }
      final span = node.sourceSpan;
      if (node is dom.Text &&
          span != null &&
          span.start.offset <= selection.start &&
          span.end.offset >= selection.end) {
        return true;
      }
      pending.addAll(node.nodes);
    }
    return false;
  }

  void _insertCloze(int index, {required bool sameCard}) {
    if (!_canInsertCloze ||
        _loading ||
        _saving ||
        _changingType ||
        _insertingImage ||
        _committedRetryPending ||
        _pendingMask != null ||
        index < 0 ||
        index >= _fields.length) {
      return;
    }
    void reject(String message) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }

    final field = _fields[index];
    final before = field.value;
    final values = [for (final controller in _fields) controller.text];
    final spans = [for (final text in values) _clozeSpans(text)];
    if (spans.any((value) => value == null)) {
      reject('Invalid or unsupported cloze markup in a field.');
      return;
    }
    if (!_safeClozeSelection(before, spans[index]!)) {
      reject(
        'Cannot add a cloze here. Select plain text or a safe insertion point.',
      );
      return;
    }
    late final int next;
    try {
      next = getNextClozeIndex(values);
    } on FormatException {
      reject('Invalid cloze number in a field.');
      return;
    }
    if (next <= 0 || next > 0x7fffffff) {
      reject('Cloze number is out of range.');
      return;
    }
    final number = sameCard ? (next > 1 ? next - 1 : 1) : next;
    final selection = before.selection;
    final prefix = '{{c$number::';
    final wrapped = '$prefix${selection.textInside(before.text)}}}';
    final text = before.text.replaceRange(
      selection.start,
      selection.end,
      wrapped,
    );
    // The resulting source must have exactly the requested new wrapper and
    // the same previous spans, shifted only by the inserted delimiters.
    final delta = wrapped.length - (selection.end - selection.start);
    final expected = [
      for (final span in spans[index]!)
        if (span.end <= selection.start)
          span
        else
          TextRange(start: span.start + delta, end: span.end + delta),
      TextRange(start: selection.start, end: selection.start + wrapped.length),
    ];
    final actual = _clozeSpans(text);
    if (actual == null ||
        actual.length != expected.length ||
        !expected.every(
          (range) => actual.any(
            (span) => span.start == range.start && span.end == range.end,
          ),
        )) {
      reject('Cannot add a cloze without changing existing markup.');
      return;
    }
    final nextSelection = selection.isCollapsed
        ? TextSelection.collapsed(offset: selection.start + prefix.length)
        : TextSelection(
            baseOffset: selection.start,
            extentOffset: selection.start + wrapped.length,
          );
    setState(() {
      _undoCase[index] = (before, text, true);
      field.value = TextEditingValue(text: text, selection: nextSelection);
    });
  }

  void _changeCase(int index, String action) {
    if (action == 'cloze-new' || action == 'cloze-same') {
      _insertCloze(index, sameCard: action == 'cloze-same');
      return;
    }
    final field = _fields[index];
    final before = field.value;
    if (before.composing.isValid) return;
    if (action == 'undo') {
      final entry = _undoCase.remove(index);
      if (entry != null && entry.$2 == before.text) {
        setState(() => field.value = entry.$1);
      }
      return;
    }
    final range = before.selection;
    final protected = _protectedMarkup;
    bool overlapsMarkup() {
      if (protected
          .allMatches(before.text)
          .any((m) => m.start < range.end && m.end > range.start)) {
        return true;
      }
      for (final ref in RegExp(
        r'&[a-zA-Z][a-zA-Z0-9]{0,31}',
      ).allMatches(before.text)) {
        if (ref.start >= range.end || ref.end <= range.start) continue;
        final raw = ref[0]!;
        if (html.parseFragment(raw).text != raw) return true;
      }
      if (!before.text.contains('<')) return false;
      // Only edit a single source text node, never a tag or a raw-text element.
      final document = html.parseFragment(before.text, generateSpans: true);
      final pending = <dom.Node>[document];
      while (pending.isNotEmpty) {
        final node = pending.removeLast();
        if (node is dom.Element &&
            const {
              'script',
              'style',
              'textarea',
              'title',
              'xmp',
              'iframe',
              'noembed',
              'noframes',
              'svg',
              'math',
              'plaintext',
              'option',
              'select',
              'template',
            }.contains(node.localName)) {
          continue;
        }
        final span = node.sourceSpan;
        if (node is dom.Text &&
            span != null &&
            span.start.offset <= range.start &&
            span.end.offset >= range.end) {
          return false;
        }
        pending.addAll(node.nodes);
      }
      return true;
    }

    var depth = 0;
    var touchesDelimiter = false;
    for (final token in RegExp(
      r'\{\{c\d+::|::|\}\}',
      caseSensitive: false,
    ).allMatches(before.text)) {
      if (token[0]!.startsWith('{{')) depth++;
      if (depth == 0) continue;
      if (token.start < range.end && token.end > range.start) {
        touchesDelimiter = true;
        break;
      }
      if (token[0] == '}}') depth--;
    }
    // Mask shape names and parameters are case-sensitive serialized data.
    if ((_content!.isImageOcclusion &&
            (_content!.imageFieldIndex == null ||
                _content!.imageFieldIndex == index)) ||
        !range.isValid ||
        range.isCollapsed ||
        touchesDelimiter ||
        overlapsMarkup()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.editSelect)),
      );
      return;
    }
    final part = range.textInside(before.text);
    final changed = switch (action) {
      'upper' => part.toUpperCase(),
      'lower' => part.toLowerCase(),
      'b' || 'i' || 'u' => '<$action>$part</$action>',
      _ => part,
    };
    final wraps = const {"b", "i", "u"}.contains(action);
    final text = before.text.replaceRange(range.start, range.end, changed);
    if (text == before.text) return;
    setState(() {
      _undoCase[index] = (before, text, wraps);
      field.value = TextEditingValue(
        text: text,
        selection: TextSelection(
          baseOffset: range.start + (wraps ? 3 : 0),
          extentOffset: range.start + changed.length - (wraps ? 4 : 0),
        ),
      );
    });
  }

  Future<void> _save() async {
    final generation = _generation;
    _OrdinaryNoteSaveRouteWitness? witness;
    var receiptConfirmed = false;
    if (_loading ||
        _changingType ||
        _saving ||
        _insertingImage ||
        _committedMediaReviewRequired ||
        _ordinarySaveRequiresReopen ||
        _content == null) {
      return;
    }
    _invalidateDuplicateCheck();
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final fields = _fields.map((field) => field.text).toList(growable: false);
      final tags = List<String>.of(_tags);
      final fieldLabels = List<String>.unmodifiable(_content!.labels);
      final media = _draftMedia;
      final draftPort = _draftMediaPort;
      final editorPort = widget.port;
      final saveOwner = _currentNoteTypeOwner;
      final saveContent = _content;
      final saveDraft = _newNoteDraft;
      final guardedOrdinarySave = _ordinaryEditor && !_committedRetryPending;
      final route = ModalRoute.of(context);
      final capturedNoteId = _resolvedNoteId;
      final scopedOrdinarySave = _requiresOrdinaryNoteReceipt;
      final Object fieldCandidate = editorPort;
      final fieldPort = fieldCandidate is NoteEditorFieldGuardedPort &&
          fieldCandidate.requiresNoteEditorFieldReceipt && _ordinaryEditor
          ? fieldCandidate : null;
      final scopedFieldSave = fieldPort != null && (widget._isNewNote || (media != null && !scopedOrdinarySave));
      final ordinaryReceipt = saveContent?.ordinarySave;
      if (scopedOrdinarySave || scopedFieldSave) {
        if (scopedFieldSave && saveContent?.fieldStructure == null) {
          throw UnsupportedError('This readable draft has no safe field identity. Copy the draft or reopen before saving.');
        }
        if ((scopedOrdinarySave && (ordinaryReceipt == null || capturedNoteId == null)) ||
            (scopedFieldSave && saveContent?.fieldStructure?.isCurrent != true) ||
            route == null) {
          throw StateError('The actual note must be reopened before saving.');
        }
        final started = _OrdinaryNoteSaveRouteWitness(route);
        witness = started;
        _ordinarySaveWitness = started;
        if (!started.current) throw StateError('The note editor is not current.');
      }
      bool ordinarySaveCurrent() =>
          mounted &&
          generation == _generation &&
          identical(editorPort, widget.port) &&
          identical(saveContent, _content) &&
          identical(saveDraft, _newNoteDraft) &&
          identical(saveOwner, _currentNoteTypeOwner) &&
          _actualOwnerValid(editorPort, saveOwner) &&
          (!(scopedOrdinarySave || scopedFieldSave) ||
              (witness?.current == true && _resolvedNoteId == capturedNoteId));
      void verifyOrdinaryReceiptRoute() {
        if (!scopedOrdinarySave || !ordinarySaveCurrent() ||
            !identical(ordinaryReceipt, saveContent?.ordinarySave)) {
          throw StateError('The note editor changed before saving.');
        }
      }
      void verifyFieldRoute() {
        if (!scopedFieldSave || !ordinarySaveCurrent() ||
            saveContent?.fieldStructure?.isCurrent != true) {
          throw StateError('The note editor or field identity changed before saving.');
        }
      }
      bool admitOrdinarySave() {
        if ((!guardedOrdinarySave && !scopedFieldSave) || ordinarySaveCurrent()) return true;
        // A same-port owner change can leave the old draft visible. In
        // particular, a note ID alone does not authorize writing the newly
        // selected physical collection. Keep the old draft for local exit.
        if (mounted &&
            generation == _generation &&
            identical(editorPort, widget.port) &&
            identical(saveContent, _content)) {
          setState(() {
            _saving = false;
            _saveError = AppLocalizations.of(context)!.noteEditorSaveError;
          });
        }
        return false;
      }

      bool savedOwnerCurrent() =>
          mounted &&
          generation == _generation &&
          identical(editorPort, widget.port) &&
          identical(saveOwner, _currentNoteTypeOwner) &&
          _actualOwnerValid(editorPort, saveOwner);
      bool isCurrent() =>
          mounted &&
          generation == _generation &&
          identical(editorPort, widget.port) &&
          identical(media, _draftMedia) &&
          (route == null || route.isCurrent);
      if (!admitOrdinarySave()) return;
      if (widget._isNewNote) {
        final port = widget.port as NewNoteEditorPort;
        final draft = _newNoteDraft!;
        final coreNoteAlreadyCommitted =
            draft.coreNote != null && draft.coreNote!.id != Int64.ZERO;
        if (!coreNoteAlreadyCommitted && media == null) {
          final result = await port.validateNewNote(draft.notetypeId, fields);
          if (!mounted || generation != _generation) return;
          if (!admitOrdinarySave()) return;
          if (result case NoteFieldsCheckFailure(:final localizedMessage)) {
            setState(() {
              _saving = false;
              _saveError =
                  localizedMessage ??
                  AppLocalizations.of(context)!.noteEditorValidationError;
            });
            _duplicateFieldsChanged(force: true);
            return;
          }
        }
        await _materializePendingMaskImage(fields);
        if (!mounted || generation != _generation) return;
        if (!admitOrdinarySave()) return;
        final cardCount = scopedFieldSave
            ? await fieldPort.saveNewNoteWithFieldReceipt(
                draft: draft, fields: fields, tags: tags,
                verifyRoute: verifyFieldRoute, media: media,
              )
            : media != null
            ? await draftPort!.saveNewNoteWithDraftMedia(
                draft: draft,
                media: media,
                fieldLabels: fieldLabels,
                fields: fields,
                tags: tags,
                isCurrent: isCurrent,
              )
            : await port.saveNewNote(draft: draft, fields: fields, tags: tags);
        if (!mounted || generation != _generation) return;
        if (!admitOrdinarySave()) return;
        _discardStagedImages(saved: fields);
        final strings = AppLocalizations.of(context)!;
        setState(() {
          _saving = false;
          _committedRetryPending = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.noteEditorAddedCards(cardCount))),
        );
        await _load(previous: draft, saved: fields);
        return;
      }
      await _materializePendingMaskImage(fields);
      if (!mounted || generation != _generation) return;
      if (!admitOrdinarySave()) return;
      if (media != null && scopedFieldSave) {
        await fieldPort.saveExistingNoteWithFieldMediaReceipt(
          content: saveContent!, noteId: capturedNoteId!, media: media,
          fields: fields, tags: tags, verifyRoute: verifyFieldRoute,
        );
        receiptConfirmed = true;
      } else if (media != null && !scopedOrdinarySave) {
        await draftPort!.saveNoteWithDraftMedia(
          noteId: _resolvedNoteId!,
          notetypeId: _content!.notetypeId!,
          media: media,
          fieldLabels: fieldLabels,
          fields: fields,
          tags: tags,
          isCurrent: isCurrent,
        );
      } else {
        if (scopedOrdinarySave) {
          verifyOrdinaryReceiptRoute();
          await ordinaryReceipt!.save(fields, tags, verifyOrdinaryReceiptRoute);
          receiptConfirmed = true;
        } else {
          await widget.port.saveNote(_resolvedNoteId!, fields, tags);
        }
      }
      if (!mounted || generation != _generation) return;
      if (receiptConfirmed && !ordinarySaveCurrent()) {
        setState(() {
          _saving = false;
          _ordinarySaveRequiresReopen = true;
          _saveError = 'The note save finished while the editor changed. Copy unsaved text, then cancel and reopen the note.';
        });
        return;
      }
      if (!admitOrdinarySave()) return;
      if (_ordinaryEditor && !savedOwnerCurrent()) {
        // The response belongs to the old editor. Do not clean up through
        // the port now attached to another collection or pop its route.
        setState(() => _saving = false);
        return;
      }
      _discardStagedImages(saved: fields);
      setState(() {
        _saving = false;
        if (_ordinaryEditor) {
          // The ordinary save is acknowledged. The private batch is no
          // longer unsaved; release only its in-memory reference, not files.
          _draftMedia = null;
          _setExitBaseline(fields: fields, tags: tags);
        }
      });
      final strings = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.noteEditorSaved)));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            generation == _generation &&
            (media == null || route == null || route.isCurrent)) {
          if (_ordinaryEditor) {
            if (route != null && route.isCurrent && savedOwnerCurrent()) {
              unawaited(
                _popOrdinaryEditor(
                  route,
                  generation,
                  editorPort,
                  stillOwned: savedOwnerCurrent,
                ),
              );
            }
          } else {
            Navigator.of(context).maybePop();
          }
        }
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      final draftNoteId = _newNoteDraft?.note?.id;
      final coreDraftNoteId = _newNoteDraft?.coreNote?.id;
      final committedButNotFlushed =
          widget._isNewNote &&
          ((draftNoteId != null && draftNoteId != Int64.ZERO) ||
              (coreDraftNoteId != null && coreDraftNoteId != Int64.ZERO) ||
              _newNoteDraft?.pendingImageOcclusionCreation != null);
      final imageNeedsInspection =
          widget._isNewNote &&
          draftNoteId != null &&
          draftNoteId != Int64.ZERO &&
          error is NoteEditorDraftMediaException &&
          error.reason == NoteEditorDraftMediaError.mediaGenerationChanged;
      final strings = AppLocalizations.of(context)!;
      setState(() {
        _saving = false;
        _committedRetryPending = committedButNotFlushed;
        _committedMediaReviewRequired = imageNeedsInspection;
        _ordinarySaveRequiresReopen = error is NoteEditorOrdinarySaveUnconfirmed;
        _saveError = _ordinarySaveRequiresReopen
            ? (error is NoteEditorOrdinarySaveUnconfirmed && error.requiresCollectionReopen
                ? 'The note storage could not be confirmed. Copy unsaved text, then close and reopen the collection before saving again.'
                : 'The note save could not be confirmed. Copy unsaved text, then cancel and reopen the note before saving again.')
            : imageNeedsInspection
            ? strings.noteEditorDraftImageCommittedChanged
            : committedButNotFlushed
            ? strings.noteEditorPendingRecoveryMessage
            : error is NoteEditorDraftMediaException
            ? switch (error.reason) {
                NoteEditorDraftMediaError.nameTaken ||
                NoteEditorDraftMediaError.mediaGenerationChanged =>
                  strings.noteEditorDraftImageConflict,
                NoteEditorDraftMediaError.publicationNotStarted =>
                  strings.noteEditorMediaInsertError,
                NoteEditorDraftMediaError.publicationUnknown =>
                  strings.noteEditorDraftImageUncertain,
                NoteEditorDraftMediaError.noteNotSaved =>
                  strings.noteEditorDraftImageNoteFailure,
              }
            : error is UnsupportedError
            ? error.message.toString()
            : strings.noteEditorSaveError;
      });
      _duplicateFieldsChanged(force: true);
    } finally {
      witness?.dispose();
      if (identical(_ordinarySaveWitness, witness)) _ordinarySaveWitness = null;
    }
  }

  Future<void> _insertImage(int fieldIndex) async {
    if (_ordinarySaveRequiresReopen || _committedMediaReviewRequired || _insertingImage ||
        widget.port is! NoteEditorMediaPort) {
      return;
    }
    final content = _content;
    if (content == null) return;
    final replacesImage =
        content.isImageOcclusion && content.imageFieldIndex == fieldIndex;
    final mediaPort = widget.port as NoteEditorMediaPort;
    final generation = _generation;
    _OrdinaryNoteSaveRouteWitness? fieldWitness;
    final Object candidate = mediaPort;
    final fieldPort = !content.isImageOcclusion && candidate is NoteEditorFieldGuardedPort &&
        candidate.requiresNoteEditorFieldReceipt ? candidate : null;
    final owner = _newNoteDraft?.owner ?? content.owner;
    bool current() =>
        mounted &&
        generation == _generation &&
        identical(content, _content) &&
        identical(mediaPort, widget.port);
    void checkOwner() {
      if (mediaPort is MaskOwnerGuard) {
        (mediaPort as MaskOwnerGuard).checkMaskOwner(owner);
      }
    }

    final draftPort = _draftMediaPort;
    final stage =
        !content.isImageOcclusion &&
        owner != null &&
        draftPort?.canStageNoteEditorMedia(owner) == true;
    final route = ModalRoute.of(context);
    var byteLimit = CollectionSqliteStorage.editorImageMaxBytes;
    if (stage) {
      final images = _draftMedia?.images;
      final remaining =
          CollectionSqliteStorage.editorImageDraftMaxBytes -
          (images?.values.fold<int>(
                0,
                (sum, image) => sum + image.bytes.length,
              ) ??
              0);
      if ((images?.length ?? 0) >=
              CollectionSqliteStorage.editorImageDraftMaxFiles ||
          remaining <= 0) {
        setState(
          () =>
              _saveError = AppLocalizations.of(context)!
                  .noteEditorDraftImageLimit,
        );
        return;
      }
      if (remaining < byteLimit) byteLimit = remaining;
    }
    _invalidateDuplicateCheck();
    setState(() => _insertingImage = true);
    try {
      if (replacesImage) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              AppLocalizations.of(context)!.noteEditorReplaceImageTitle,
            ),
            content: Text(
              AppLocalizations.of(context)!.noteEditorReplaceImageMasks,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(AppLocalizations.of(context)!.noteEditorCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(AppLocalizations.of(context)!.noteEditorContinue),
              ),
            ],
          ),
        );
        if (confirmed != true || !current()) return;
      }

      final picker = widget.imagePicker;
      final picked = stage && picker is BoundedNoteEditorImagePicker
          ? await (picker as BoundedNoteEditorImagePicker)
                .pickImageWithByteLimit(byteLimit)
          : await picker.pickImage();
      if (picked == null || !current()) return;
      if (fieldPort != null) {
        if (route == null || content.fieldStructure?.isCurrent != true) {
          throw StateError('The note fields changed; reopen the editor.');
        }
        await awaitFieldEditorPickerRoute(route, current);
        if (!current()) return;
        fieldWitness = _OrdinaryNoteSaveRouteWitness(route);
      }
      void verifyFieldRoute() {
        if (!current() || fieldWitness?.current != true ||
            content.fieldStructure?.isCurrent != true) {
          throw StateError('The note fields changed; reopen the editor.');
        }
      }
      checkOwner();
      final String filename;
      if (stage) {
        if (route != null && !route.isCurrent) return;
        final media = _draftMedia ??= NoteEditorDraftMedia(owner);
        final bytes =
            picked.bytes.length +
            media.images.values.fold<int>(
              0,
              (sum, image) => sum + image.bytes.length,
            );
        if (picked.bytes.length > CollectionSqliteStorage.editorImageMaxBytes ||
            bytes > CollectionSqliteStorage.editorImageDraftMaxBytes ||
            media.images.length >=
                CollectionSqliteStorage.editorImageDraftMaxFiles) {
          if (!mounted) return;
          _saveError = AppLocalizations.of(context)!.noteEditorDraftImageLimit;
          return;
        }
        if (fieldPort != null) verifyFieldRoute();
        filename = await draftPort!.suggestNoteEditorDraftImage(media, picked);
        if (!current() || (route != null && !route.isCurrent)) return;
        if (fieldPort != null) verifyFieldRoute();
        checkOwner();
        media.images[filename] = NoteEditorDraftImage(picked.bytes);
      } else {
        filename = fieldPort != null
            ? await fieldPort.addImageWithFieldReceipt(
                content: content, image: picked, verifyRoute: verifyFieldRoute,
              )
            : await mediaPort.addImage(
          picked,
          retainForImageOcclusion:
              widget._isNewNote && content.isImageOcclusion,
        );
        if (!current()) {
          if (fieldPort == null) mediaPort.discardImage(filename);
          return;
        }
        checkOwner();
        if (fieldPort != null) {
          try {
            verifyFieldRoute();
          } catch (_) {
            throw NoteEditorImmediateMediaUnconfirmed(filename, true);
          }
        }
        _uploadedMedia.add(filename);
      }
      if (widget._isNewNote && content.isImageOcclusion) {
        _stagedImageNames.add(filename);
      }
      final controller = _fields[fieldIndex];
      final value = replacesImage
          ? controller.value.copyWith(
              selection: TextSelection(
                baseOffset: 0,
                extentOffset: controller.text.length,
              ),
            )
          : controller.value;
      controller.value = insertNoteEditorMarkup(
        value,
        noteEditorImageMarkup(filename),
      );
      if (fieldPort != null && !stage) {
        try {
          fieldPort.acknowledgeImmediateImage(
            content: content, filename: filename, verifyRoute: verifyFieldRoute,
          );
        } catch (_) {
          throw NoteEditorImmediateMediaUnconfirmed(filename, true);
        }
      }
    } catch (error) {
      if (!mounted) return;
      if (current()) {
        final strings = AppLocalizations.of(context)!;
        setState(() {
          if (error is NoteEditorImmediateMediaUnconfirmed) {
            _committedMediaReviewRequired = true;
            _saveError = error.publishedKnown
                ? 'Image "${error.filename}" was published, but this editor changed. Copy your text, reopen and inspect the existing image before inserting again.'
                : 'Publication of "${error.filename}" is unconfirmed. Copy your text, reopen and inspect media before inserting again.';
          } else {
            _saveError = error is NoteEditorImageByteLimit
              ? strings.noteEditorDraftImageLimit
              : strings.noteEditorMediaInsertError;
          }
        });
      }
    } finally {
      fieldWitness?.dispose();
      if (current()) {
        setState(() => _insertingImage = false);
        _duplicateFieldsChanged(force: true);
      }
    }
  }

  int _maskFloor = 0;
  Future<void> _materializePendingMaskImage(List<String> fields) async {
    final pending = _pendingMask;
    if (pending == null) return;
    final media = widget.port as NoteEditorMediaPort;
    final owner = _newNoteDraft?.owner ?? _content!.owner;
    void checkOwner() {
      if (media is MaskOwnerGuard) {
        (media as MaskOwnerGuard).checkMaskOwner(owner);
      }
    }

    checkOwner();
    final name = await pending.materialize(
      fields,
      (image) =>
          media.addImage(image, retainForImageOcclusion: widget._isNewNote),
    );
    if (media is MaskOwnerGuard) {
      final guard = media as MaskOwnerGuard;
      Future<void> cleanup() =>
          guard.discardUnusedMask(owner, name, pending.image);
      if (mounted && identical(_pendingMask, pending)) {
        _maskCleanup[name] = cleanup;
      } else {
        _queueCleanup(cleanup);
      }
    }
    if (!mounted || !identical(_pendingMask, pending)) {
      media.discardImage(name);
      throw StateError('Editor changed');
    }
    checkOwner();
    _uploadedMedia.add(name);
    _stagedImageNames.add(name);
    // The upload has committed independently of the note. If saving fails,
    // retry the actual returned name without creating another media file.
    _fields[pending.index].text = fields[pending.index];
    _pendingMask = null;
  }

  Future<void> _editMasks() async {
    final generation = _generation;
    final port = widget.port;
    final media = port is NoteEditorMediaPort
        ? port as NoteEditorMediaPort
        : null;
    MaskFrame? frame;
    final fields = _fields;
    final content = _content!;
    setState(() {
      _insertingImage = true;
      _saveError = null;
    });
    try {
      final pending = _pendingMask;
      final (index, bytes, floor) = pending != null
          ? (pending.maskIndex, pending.image.bytes, _maskFloor)
          : await (widget.port as MaskPort).loadMaskImage(
              _newNoteDraft?.notetypeId ?? content.notetypeId!,
              _resolvedNoteId,
              content.imageFieldIndex!,
              fields.map((e) => e.text).toList(),
            );
      if (!mounted || fields != _fields) return;
      final masks = Mask.parse(fields[index].text);
      final image = await maskImage(bytes);
      if (!mounted || fields != _fields) {
        image.dispose();
        return;
      }
      final result = await showDialog<(String, int)>(
        context: context,
        builder: (_) => MaskEditor(
          onTransform: media?.canInsertImages == true ? (v) => frame = v : null,
          initial: masks,
          image: image,
          floor: floor > _maskFloor ? floor : _maskFloor,
        ),
      );
      if (result != null && mounted && fields == _fields) {
        if (frame != null) {
          final png = await frame!.render(bytes);
          if (!mounted || generation != _generation || fields != _fields) {
            return;
          }
          final imageIndex = content.imageFieldIndex!;
          _pendingMask = PendingMaskImage(
            imageIndex,
            fields[imageIndex].text,
            png,
            maskIndex: index,
          );
        }
        fields[index].text = result.$1;
        _maskFloor = result.$2;
      }
    } catch (_) {
      if (mounted && fields == _fields) {
        setState(() => _saveError = AppLocalizations.of(context)!.maskError);
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _insertingImage = false);
      }
    }
  }

  Future<void> _popOrdinaryEditor(
    ModalRoute<dynamic> route,
    int generation,
    NoteEditorPort port, {
    bool Function()? stillOwned,
    bool localOnly = false,
  }) async {
    final navigator = route.navigator;
    bool current() =>
        mounted &&
        generation == _generation &&
        identical(widget.port, port) &&
        identical(ModalRoute.of(context), route) &&
        route.isCurrent &&
        navigator != null &&
        navigator.mounted &&
        stillOwned?.call() != false &&
        !_saving &&
        !_changingType &&
        !_insertingImage;
    if (!current() || !navigator!.canPop()) return;
    final permit = Object();
    setState(() => _ordinaryExitPermit = permit);
    await WidgetsBinding.instance.endOfFrame;
    bool popped = false;
    try {
      if (current() && identical(_ordinaryExitPermit, permit)) {
        if (localOnly) {
          _localOnlyExit = (
            generation: generation,
            port: port,
            content: _content,
            fields: _fields,
            media: _draftMedia,
          );
          // Preserve the exact local-only marker until disposal after the
          // route's pop animation, but not if maybePop is refused.
          unawaited(route.popped.then((_) => popped = true));
        }
        await navigator.maybePop();
        await Future<void>.value();
      }
    } finally {
      if (mounted && identical(_ordinaryExitPermit, permit)) {
        setState(() {
          _ordinaryExitPermit = null;
          if (localOnly && !popped) _localOnlyExit = null;
        });
      }
    }
  }

  Future<void> _cancelOrdinary() async {
    if (_ordinaryExitOperation != null ||
        _saving ||
        _changingType ||
        _insertingImage) {
      return;
    }
    final generation = _generation;
    final port = widget.port;
    final owner = _currentNoteTypeOwner;
    final content = _content;
    final controllers = _fields;
    final media = _draftMedia;
    final fields = [for (final field in controllers) field.text];
    final tags = List<String>.of(_tags);
    final route = ModalRoute.of(context);
    final navigator = route?.navigator;
    final onCancel = widget.onCancel;
    if (route == null || navigator == null || !route.isCurrent) return;
    final operation = Object();
    _ordinaryExitOperation = operation;
    bool ownsRequest() =>
        mounted &&
        identical(_ordinaryExitOperation, operation) &&
        generation == _generation &&
        identical(widget.port, port) &&
        identical(_currentNoteTypeOwner, owner) &&
        identical(content, _content) &&
        identical(controllers, _fields) &&
        identical(media, _draftMedia) &&
        listEquals(fields, [for (final field in _fields) field.text]) &&
        listEquals(tags, _tags) &&
        identical(widget.onCancel, onCancel) &&
        route.isActive &&
        identical(ModalRoute.of(context), route) &&
        identical(route.navigator, navigator) &&
        navigator.mounted &&
        !_saving &&
        !_changingType &&
        !_insertingImage &&
        !_committedRetryPending;
    final ownerWasValid = _actualOwnerValid(port, owner);
    bool ownerCurrent() =>
        ownsRequest() && _actualOwnerValid(port, owner) == ownerWasValid;

    try {
      if (!ownerCurrent()) return;
      if (_ordinaryDirty || !ownerWasValid) {
        final strings = AppLocalizations.of(context)!;
        late final DialogRoute<bool> dialog;
        void finish(bool discard) {
          // A retained callback must never pop an overlay or another editor.
          if (!navigator.mounted ||
              !identical(dialog.navigator, navigator) ||
              !dialog.isCurrent) {
            return;
          }
          navigator.pop<bool>(
            ownerCurrent() && identical(_discardDialog, dialog)
                ? discard
                : null,
          );
        }

        dialog = DialogRoute<bool>(
          context: context,
          themes: InheritedTheme.capture(from: context, to: navigator.context),
          builder: (_) => AlertDialog(
            title: Text(strings.discardChanges),
            actions: [
              TextButton(
                onPressed: () => finish(false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => finish(true),
                child: Text(strings.discardChanges),
              ),
            ],
          ),
        );
        _discardDialog = dialog;
        final discard = await navigator.push(dialog);
        if (identical(_discardDialog, dialog)) _discardDialog = null;
        if (discard != true || !ownerCurrent() || !route.isCurrent) return;
      }
      if (!ownerCurrent() || !route.isCurrent) return;
      if (onCancel != null) {
        // A custom embedding callback is not authority to close or mutate
        // its now-stale containing context. Production editors use their
        // own pushed route; do not invoke a stale callback or pop its parent.
        if (!ownerWasValid) return;
        _discardStagedImages();
        onCancel();
      } else {
        // Disposal retains the existing cleanup behavior. No draft byte or
        // staged name is released merely because the dialog was opened.
        await _popOrdinaryEditor(
          route,
          generation,
          port,
          stillOwned: ownerCurrent,
          localOnly: !ownerWasValid,
        );
      }
    } finally {
      if (identical(_ordinaryExitOperation, operation)) {
        _ordinaryExitOperation = null;
      }
    }
  }

  Future<void> _cancel() async {
    if (_changingType ||
        _saving ||
        _insertingImage ||
        _pendingRecoveryDialogOpen) {
      return;
    }
    if (!_committedRetryPending && _ordinaryEditor) {
      await _cancelOrdinary();
      return;
    }
    final navigator = widget.onCancel == null ? Navigator.of(context) : null;
    if (_committedRetryPending && _canLeaveCommittedRecovery) {
      _pendingRecoveryDialogOpen = true;
      final strings = AppLocalizations.of(context)!;
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.noteEditorPendingRecoveryTitle),
          content: Text(
            _committedMediaReviewRequired
                ? strings.noteEditorDraftImageCommittedChanged
                : strings.noteEditorPendingRecoveryMessage,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.noteEditorCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.noteEditorLeaveAnyway),
            ),
          ],
        ),
      );
      _pendingRecoveryDialogOpen = false;
      if (!mounted || leave != true) return;
      setState(() => _allowPendingRecoveryExit = true);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    _discardStagedImages();
    final onCancel = widget.onCancel;
    if (onCancel != null) {
      onCancel();
    } else {
      navigator!.maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    _lastOrdinaryDirty = _ordinaryDirty;
    return PopScope(
      canPop:
          !_changingType &&
          !_saving &&
          !_insertingImage &&
          (!_committedRetryPending ||
              (_canLeaveCommittedRecovery && _allowPendingRecoveryExit)) &&
          (_committedRetryPending ||
              !_ordinaryDirty ||
              _ordinaryExitPermit != null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _allowPendingRecoveryExit) {
          setState(() => _allowPendingRecoveryExit = false);
          return;
        }
        if (!didPop &&
            !_saving &&
            _committedRetryPending &&
            _canLeaveCommittedRecovery &&
            !_allowPendingRecoveryExit) {
          unawaited(_cancel());
        } else if (!didPop &&
            !_committedRetryPending &&
            _ordinaryDirty &&
            _ordinaryExitPermit == null &&
            !_saving &&
            !_changingType &&
            !_insertingImage) {
          unawaited(_cancelOrdinary());
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget._isNewNote
                ? strings.noteEditorAddTitle
                : strings.noteEditorTitle,
          ),
          leading: IconButton(
            tooltip: strings.noteEditorCancel,
            onPressed:
                _changingType ||
                    _saving ||
                    _insertingImage ||
                    (_committedRetryPending && !_canLeaveCommittedRecovery)
                ? null
                : _cancel,
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            if (_content != null &&
                !_loading &&
                !_committedRetryPending &&
                _fields.isNotEmpty)
              PopupMenuButton<String>(
                tooltip: strings.editCase,
                icon: const Icon(Icons.text_fields),
                enabled:
                    !_saving &&
                    !_changingType &&
                    !_insertingImage &&
                    !_committedRetryPending,
                onOpened: () {
                  final index = _lastField;
                  _clozeMenuTarget =
                      _canInsertCloze && index >= 0 && index < _fields.length
                      ? (
                          generation: _generation,
                          index: index,
                          field: _fields[index],
                        )
                      : null;
                },
                onCanceled: () => _clozeMenuTarget = null,
                onSelected: (value) {
                  final target = _clozeMenuTarget;
                  _clozeMenuTarget = null;
                  if (value == 'cloze-new' || value == 'cloze-same') {
                    if (!mounted ||
                        target == null ||
                        target.generation != _generation ||
                        target.index != _lastField ||
                        target.index < 0 ||
                        target.index >= _fields.length ||
                        !identical(target.field, _fields[target.index])) {
                      return;
                    }
                    _changeCase(target.index, value);
                    _focusFor(target.index).requestFocus();
                    return;
                  }
                  if (value == 'paste-html') {
                    unawaited(_pasteHtml());
                    return;
                  }
                  if (value == 'toolbar') {
                    setState(() => _toolbar = !_toolbar);
                    return;
                  }
                  if (value == 'copy') {
                    _duplicate();
                    return;
                  }
                  _changeCase(_lastField, value);
                  _focusFor(_lastField).requestFocus();
                },
                itemBuilder: (_) => [
                  if (!widget._isNewNote &&
                      widget.port is NewNoteEditorPort &&
                      _content != null &&
                      !_content!.isImageOcclusion)
                    PopupMenuItem(
                      value: 'copy',
                      enabled: _stagedImageNames.isEmpty,
                      child: Text(strings.editCopy),
                    ),
                  if (!_content!.isImageOcclusion)
                    CheckedPopupMenuItem(
                      value: 'toolbar',
                      checked: _toolbar,
                      child: Text(strings.editToolbar),
                    ),
                  if (!_content!.isImageOcclusion)
                    PopupMenuItem(
                      key: const Key('note-paste-html'),
                      value: 'paste-html',
                      child: Text(
                        '${MaterialLocalizations.of(context).pasteButtonLabel} HTML',
                      ),
                    ),
                  if (_canInsertCloze) ...[
                    const PopupMenuItem(
                      value: 'cloze-new',
                      child: Text(_clozeNewLabel),
                    ),
                    const PopupMenuItem(
                      value: 'cloze-same',
                      child: Text(_clozeSameLabel),
                    ),
                  ],
                  PopupMenuItem(value: 'upper', child: Text(strings.editUpper)),
                  PopupMenuItem(value: 'lower', child: Text(strings.editLower)),
                  if (_undoCase[_lastField]?.$2 == _fields[_lastField].text)
                    PopupMenuItem(
                      value: 'undo',
                      child: Text(
                        _undoCase[_lastField]!.$3
                            ? strings.controlsUndoFormatting
                            : strings.editRevert,
                      ),
                    ),
                ],
              ),
            if (widget.port is NoteTypeManagementPort &&
                (widget.port as NoteTypeManagementPort).canManageNoteTypes &&
                !_loading)
              PopupMenuButton<String>(
                key: const Key('note-editor-manage-types'),
                enabled:
                    _pendingMask == null &&
                    !_saving &&
                    !_changingType &&
                    !_insertingImage &&
                    !_committedRetryPending,
                tooltip: strings.noteEditorManageTypes,
                onSelected: _manageNoteTypes,
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'add-basic',
                    child: Text(strings.noteEditorAddBasicType),
                  ),
                  PopupMenuItem(
                    value: 'add-cloze',
                    child: Text(strings.noteEditorAddClozeType),
                  ),
                  PopupMenuItem(
                    value: 'add-image-occlusion',
                    child: Text(strings.noteEditorAddImageOcclusionType),
                  ),
                  if (_currentNoteTypeId != null &&
                      widget.port is CoreNoteTypeCopyPort &&
                      (widget.port as CoreNoteTypeCopyPort)
                          .canCopyCoreNoteType(_currentNoteTypeOwner))
                    PopupMenuItem(
                      key: const Key('note-editor-copy-note-type'),
                      enabled: !_copyTypeRequiresReopen,
                      value: 'copy-core',
                      child: Text(
                        '${MaterialLocalizations.of(context).copyButtonLabel}: '
                        '${strings.browserFilterNoteTypes}',
                      ),
                    ),
                  if (_renameProvenance case final provenance?)
                    if (_renameDisplayedName != null &&
                        widget.port is CoreNoteTypeRenamePort &&
                        (widget.port as CoreNoteTypeRenamePort)
                            .canRenameCoreNoteType(provenance))
                      PopupMenuItem(
                        key: const Key('note-editor-rename-note-type'),
                        enabled: !_renameTypeRequiresReopen,
                        value: 'rename-core',
                        child: Text(
                          '${strings.rename}: ${strings.browserFilterNoteTypes}',
                        ),
                      ),
                  if (_newNoteDraft == null &&
                      _content?.notetypeId != null) ...[
                    PopupMenuItem(
                      value: 'remove',
                      enabled: !_ordinaryDirty,
                      child: Text(strings.noteEditorRemoveCurrentType),
                    ),
                    PopupMenuItem(
                      value: 'restore',
                      enabled: !_ordinaryDirty,
                      child: Text(strings.noteEditorRestoreCurrentType),
                    ),
                  ],
                ],
              ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? _buildLoadError(strings)
            : _buildFields(strings),
      ),
    );
  }

  Widget _buildLoadError(AppLocalizations strings) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_loadError!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: Text(strings.tryAgain)),
        ],
      ),
    ),
  );

  Widget _buildFields(AppLocalizations strings) => LayoutBuilder(
    builder: (context, constraints) => Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: constraints.maxWidth < 600 ? 16 : 32,
            vertical: 24,
          ),
          children: [
            if (widget._isNewNote) ...[
              if (_newNoteDraft!.noteTypes.isNotEmpty) ...[
                Text(
                  strings.noteEditorNoteType,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                KeyedSubtree(
                  key: const Key('note-editor-select-note-type'),
                  child: DropdownButtonFormField<Int64>(
                    key: ValueKey(
                      'note-editor-select-note-type-'
                      '${_newNoteDraft!.notetypeId}-$_noteTypeSelectionRevision',
                    ),
                    initialValue: _newNoteDraft!.notetypeId,
                    decoration: InputDecoration(
                      suffixIcon: widget.port is CardTemplateEditorPort
                          ? IconButton(
                              key: const Key('note-editor-edit-card-templates'),
                              tooltip: strings.editCardTemplates,
                              visualDensity: VisualDensity.compact,
                              onPressed:
                                  _saving ||
                                      _changingType ||
                                      _committedRetryPending
                                  ? null
                                  : _openCardTemplateEditor,
                              icon: const Icon(Icons.edit_note_outlined),
                            )
                          : null,
                    ),
                    items: [
                      for (final type in _newNoteDraft!.noteTypes)
                        DropdownMenuItem(
                          value: type.id,
                          child: Text(type.name),
                        ),
                    ],
                    onChanged:
                        _pendingMask != null ||
                            _saving ||
                            _changingType ||
                            _insertingImage ||
                            _committedRetryPending
                        ? null
                        : (id) {
                            if (id != null) _selectNoteType(id);
                          },
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Text(
                strings.noteEditorDeck,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('note-editor-select-deck'),
                onPressed:
                    _saving ||
                        _changingType ||
                        _insertingImage ||
                        _committedRetryPending
                    ? null
                    : _selectDeck,
                icon: const Icon(Icons.folder_open_outlined),
                label: Text(
                  _newNoteDraft!.deckName.isEmpty
                      ? strings.noteEditorChooseDeck
                      : _newNoteDraft!.deckName,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (!widget._isNewNote &&
                widget.port is ExistingNoteTypeChangePort &&
                !(widget.port as ExistingNoteTypeChangePort)
                    .canChangeExistingNoteType)
              ListTile(
                enabled: false,
                contentPadding: EdgeInsets.zero,
                title: Text(strings.noteEditorNoteType),
                subtitle: Text(strings.mappingUnavailable),
              ),
            if (!widget._isNewNote &&
                widget.port is ExistingNoteTypeChangePort &&
                (widget.port as ExistingNoteTypeChangePort)
                    .canChangeExistingNoteType &&
                _content!.noteTypes.length > 1) ...[
              Text(
                strings.noteEditorNoteType,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<Int64>(
                key: ValueKey(
                  'note-editor-existing-type-${_content!.notetypeId}-$_conversionRevision',
                ),
                initialValue: _content!.notetypeId,
                decoration: const InputDecoration(),
                items: [
                  for (final type in _content!.noteTypes)
                    DropdownMenuItem(value: type.id, child: Text(type.name)),
                ],
                onChanged:
                    _pendingMask != null ||
                        _ordinarySaveRequiresReopen ||
                        _saving ||
                        _changingType ||
                        _insertingImage ||
                        _committedRetryPending
                    ? null
                    : (id) {
                        if (id != null && id != _content!.notetypeId) {
                          _changeExistingNoteType(id);
                        }
                      },
              ),
              const SizedBox(height: 20),
            ],
            if (_content!.isImageOcclusion && widget.port is MaskPort)
              OutlinedButton.icon(
                onPressed:
                    _saving ||
                        _changingType ||
                        _insertingImage ||
                        _committedRetryPending
                    ? null
                    : _editMasks,
                icon: const Icon(Icons.crop_square),
                label: Text(strings.maskEdit),
              ),
            if (_toolbar && !_content!.isImageOcclusion)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final action in [
                      ('b', strings.editBold, Icons.format_bold),
                      ('i', strings.editItalic, Icons.format_italic),
                      ('u', strings.editUnderline, Icons.format_underline),
                      if (_canInsertCloze) ...[
                        ('cloze-new', _clozeNewLabel, Icons.add_box_outlined),
                        ('cloze-same', _clozeSameLabel, Icons.content_copy),
                      ],
                      (
                        'undo',
                        _undoCase[_lastField]?.$3 == false
                            ? strings.editRevert
                            : strings.controlsUndoFormatting,
                        Icons.undo,
                      ),
                    ])
                      IconButton(
                        key: ValueKey('format-${action.$1}'),
                        tooltip: action.$2,
                        icon: Icon(action.$3),
                        onPressed:
                            (action.$1 == "undo" &&
                                    _undoCase[_lastField]?.$2 !=
                                        _fields[_lastField].text) ||
                                _saving ||
                                _changingType ||
                                _insertingImage ||
                                _committedRetryPending
                            ? null
                            : () {
                                _changeCase(_lastField, action.$1);
                                _focusFor(_lastField).requestFocus();
                              },
                      ),
                  ],
                ),
              ),
            FocusTraversalGroup(
              child: Column(
                children: [
                  for (
                    var index = 0;
                    index < _content!.labels.length;
                    index++
                  ) ...[
                    TextField(
                      key: Key('note-field-$index'),
                      controller: _fields[index],
                      readOnly: _pendingMask?.index == index,
                      focusNode: _focusFor(index),
                      hintLocales: _fieldInputHint(index),
                      onChanged: (_) => setState(() {
                        _lastField = index;
                        _undoCase.remove(index);
                      }),
                      enabled:
                          !_saving &&
                          !_changingType &&
                          !_insertingImage &&
                          !_committedRetryPending,
                      minLines: 3,
                      maxLines: 8,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: _content!.labels[index],
                        prefixIcon:
                            _newNoteDraft?.stickyFields.contains(index) ==
                                    true &&
                                !_content!.isImageOcclusion
                            ? Tooltip(
                                message: strings.noteEditorSticky,
                                child: const Icon(Icons.push_pin_outlined),
                              )
                            : null,
                        alignLabelWithHint: true,
                        border: const OutlineInputBorder(),
                        suffixIcon: widget.port is NoteEditorMediaPort
                            ? IconButton(
                                key: Key('note-editor-insert-image-$index'),
                                tooltip:
                                    (widget.port as NoteEditorMediaPort)
                                        .canInsertImages
                                    ? strings.noteEditorInsertImage
                                    : strings.noteEditorMediaUnavailable,
                                onPressed:
                                    _saving ||
                                        _changingType ||
                                        _insertingImage ||
                                        _committedRetryPending ||
                                        _ordinarySaveRequiresReopen ||
                                        _committedMediaReviewRequired ||
                                        _pendingMask?.index == index ||
                                        !(widget.port as NoteEditorMediaPort)
                                            .canInsertImages
                                    ? null
                                    : () => _insertImage(index),
                                icon: const Icon(Icons.image_outlined),
                              )
                            : null,
                      ),
                    ),
                    if (index == 0) ?_duplicateMessage(),
                    const SizedBox(height: 20),
                  ],
                ],
              ),
            ),
            Text(
              strings.noteEditorTags,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final tag in _tags)
                  InputChip(
                    key: Key('note-editor-tag-$tag'),
                    label: Text(tag),
                    onDeleted:
                        _saving ||
                            _changingType ||
                            _insertingImage ||
                            _committedRetryPending
                        ? null
                        : () => setState(() => _tags.remove(tag)),
                  ),
                OutlinedButton.icon(
                  key: const Key('note-editor-tags'),
                  onPressed:
                      _saving ||
                          _changingType ||
                          _insertingImage ||
                          _committedRetryPending
                      ? null
                      : _editTags,
                  icon: const Icon(Icons.sell_outlined),
                  label: Text(strings.noteEditorEditTags),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (_uploadedMedia.isNotEmpty) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  [strings.noteMediaRecovery, ..._uploadedMedia].join('\n'),
                  key: const Key('note-media-recovery'),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_ordinaryNoteSaveUnavailable) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  '${strings.noteEditorValidationError} Ordinary Save is unavailable for this stored field structure. Copy unsaved text or cancel and reopen the note.',
                  key: const Key('note-editor-ordinary-save-unavailable'),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_saveError case final error?) ...[
              Semantics(liveRegion: true, child: Text(error)),
              const SizedBox(height: 12),
            ],
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 12,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed:
                      _changingType ||
                          _saving ||
                          _insertingImage ||
                          (_committedRetryPending &&
                              !_canLeaveCommittedRecovery)
                      ? null
                      : _cancel,
                  child: Text(strings.noteEditorCancel),
                ),
                FilledButton.icon(
                  key: const Key('note-editor-save'),
                  onPressed:
                      _saving ||
                          _changingType ||
                          _insertingImage ||
                          _committedMediaReviewRequired ||
                          _ordinarySaveRequiresReopen ||
                          _ordinaryNoteSaveUnavailable
                      ? null
                      : _save,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    _saving ? strings.noteEditorSaving : strings.noteEditorSave,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _editTags() async {
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => _NoteTagsDialog(
        selectedTags: _tags,
        allTags: _content!.availableTags,
      ),
    );
    if (result != null && mounted) {
      final unchangedSelection =
          result.length == _tags.length &&
          _tags.every(
            (tag) => result.any((selected) => compareTag(tag, selected) == 0),
          );
      setState(() => _tags = unchangedSelection ? List.of(_tags) : result);
    }
  }

  Future<void> _selectDeck() async {
    final generation = _generation;
    final port = widget.port as NewNoteEditorPort;
    final selected = await showDialog<NewNoteEditorDeck>(
      context: context,
      builder: (context) => _NewNoteDeckDialog(port: port),
    );
    if (selected != null && mounted && generation == _generation) {
      setState(() {
        _newNoteDraft = _newNoteDraft!.copyWith(
          deckId: selected.id,
          deckName: selected.name,
        );
        _saveError = null;
      });
      _duplicateFieldsChanged(force: true);
    }
  }

  Future<void> _selectNoteType(Int64 notetypeId) async {
    final generation = _generation;
    _OrdinaryNoteSaveRouteWitness? fieldWitness;
    final draft = _newNoteDraft!;
    final wasDirty = _ordinaryDirty;
    if (notetypeId == draft.notetypeId || _changingType || _insertingImage) {
      return;
    }
    // This port also persists model/deck defaults while changing type.
    // Stop before the call, not after a returned IO draft.
    if (_draftImagesBlockConversion ||
        (_draftMedia != null &&
            draft.note?.id != null &&
            draft.note!.id != Int64.ZERO)) {
      setState(() {
        _noteTypeSelectionRevision++;
        _saveError = AppLocalizations.of(context)!.noteEditorDraftImageConvert;
      });
      return;
    }
    _invalidateDuplicateCheck();
    setState(() {
      _changingType = true;
      _saveError = null;
    });
    try {
      final fields = _fields.map((field) => field.text).toList(growable: false);
      final tags = List<String>.of(_tags);
      final media = _draftMedia;
      final editorPort = widget.port;
      final route = ModalRoute.of(context);
      final Object candidate = editorPort;
      final fieldPort = candidate is NoteEditorFieldGuardedPort &&
          candidate.requiresNoteEditorFieldReceipt ? candidate : null;
      if (fieldPort != null) {
        if (route == null || draft.content.fieldStructure?.isCurrent != true) {
          throw StateError('The draft field identities changed.');
        }
        await awaitFieldEditorPickerRoute(route, () =>
          mounted && generation == _generation && identical(editorPort, widget.port) &&
          identical(draft, _newNoteDraft) && identical(media, _draftMedia));
        if (!mounted || generation != _generation) return;
        fieldWitness = _OrdinaryNoteSaveRouteWitness(route);
      }
      bool isCurrent() =>
          mounted &&
          generation == _generation &&
          identical(editorPort, widget.port) &&
          identical(media, _draftMedia) &&
          (route == null || route.isCurrent) &&
          (fieldPort == null ||
              (fieldWitness?.current == true && identical(draft, _newNoteDraft)));
      void verifyFieldRoute() {
        if (!isCurrent() || draft.content.fieldStructure?.isCurrent != true) {
          throw StateError('The draft field identities changed.');
        }
      }
      final updated = fieldPort != null
          ? await fieldPort.changeNewNoteTypeWithFieldReceipt(
              draft: draft, notetypeId: notetypeId, fields: fields, tags: tags,
              media: media, verifyRoute: verifyFieldRoute,
            )
          : media == null
          ? await (editorPort as NewNoteEditorPort).changeNewNoteType(
              draft: draft,
              notetypeId: notetypeId,
              fields: fields,
              tags: tags,
            )
          : await (editorPort as LocalNoteEditorDraftMediaPort)
                .changeNewNoteTypeWithDraftMedia(
                  draft: draft,
                  media: media,
                  notetypeId: notetypeId,
                  fields: fields,
                  tags: tags,
                  isCurrent: isCurrent,
                );
      if (!mounted || generation != _generation) return;
      if (fieldPort != null && !isCurrent()) throw StateError('The editor changed.');
      if (updated.content.isImageOcclusion) _draftMedia = null;
      if (!updated.content.isImageOcclusion) {
        _discardStagedImages(endDraft: false);
      }
      _disposeFields();
      setState(() {
        _newNoteDraft = updated;
        _content = updated.content;
        _fields = [
          for (final value in updated.content.values)
            TextEditingController(text: value),
        ];
        _tags = List.of(updated.content.tags);
        _changingType = false;
      });
      if (_ordinaryEditor) {
        // A new type can persist defaults and replace field controllers.
        // Prior unsaved input is not an authoritative note save.
        _setExitBaseline(preserveDirty: wasDirty);
      }
      _bindDirtyFields();
      _bindDuplicateCheck();
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _changingType = false;
        _noteTypeSelectionRevision++;
        _saveError = AppLocalizations.of(context)!.noteEditorSaveError;
      });
      _duplicateFieldsChanged(force: true);
    } finally {
      fieldWitness?.dispose();
    }
  }

  Future<void> _changeExistingNoteType(Int64 notetypeId) async {
    final generation = _generation;
    final noteId = _resolvedNoteId;
    final port = widget.port;
    if (noteId == null ||
        port is! ExistingNoteTypeChangePort ||
        _ordinarySaveRequiresReopen ||
        _insertingImage) {
      return;
    }
    if (_draftImagesBlockConversion) {
      setState(() {
        _conversionRevision++;
        _saveError = AppLocalizations.of(context)!.noteEditorDraftImageConvert;
      });
      return;
    }
    final typePort = port as ExistingNoteTypeChangePort;
    final media = _draftMedia;
    final original = _content;
    final Object candidate = port;
    final guardedCandidate = candidate is NoteEditorFieldGuardedPort ? candidate : null;
    final fieldPort = guardedCandidate?.requiresNoteEditorFieldReceipt == true &&
        candidate is NoteEditorFieldConversionPort ? candidate : null;
    _OrdinaryNoteSaveRouteWitness? fieldWitness;
    final scopedPort = port is LocalNoteEditorDraftConversionPort
        ? port as LocalNoteEditorDraftConversionPort
        : null;
    if (media != null && (scopedPort == null || original == null)) {
      setState(() {
        _conversionRevision++;
        _saveError = AppLocalizations.of(context)!.noteEditorDraftImageConvert;
      });
      return;
    }
    final route = ModalRoute.of(context);
    bool isCurrent() =>
        mounted &&
        generation == _generation &&
        identical(port, widget.port) &&
        identical(media, _draftMedia) &&
        (route == null || route.isCurrent) &&
        fieldWitness?.current != false;
    bool sourceCurrent() => mounted && generation == _generation &&
        identical(port, widget.port) && identical(original, _content) &&
        identical(media, _draftMedia) && original?.fieldStructure?.isCurrent == true;
    void verifyFieldRoute() {
      if (!sourceCurrent() || !isCurrent()) throw StateError('The conversion editor changed.');
    }
    setState(() {
      _changingType = true;
      _saveError = null;
    });
    try {
      if (fieldPort != null) {
        if (route == null) throw StateError('The original editor route is missing.');
        await awaitFieldEditorPickerRoute(route, sourceCurrent);
        if (!mounted || generation != _generation) return;
        fieldWitness = _OrdinaryNoteSaveRouteWitness(route);
        verifyFieldRoute();
      }
      final prepared = fieldPort != null
          ? await fieldPort.prepareFieldConversion(
              original: original!, noteId: noteId, target: notetypeId,
              verifyRoute: verifyFieldRoute,
            )
          : media == null
          ? null
          : await scopedPort!.prepareDraftMediaConversion(
              media: media,
              original: original!,
              noteId: noteId,
              target: notetypeId,
              isCurrent: isCurrent,
            );
      final info =
          prepared?.info ??
          await typePort.prepareConversion(noteId, notetypeId);
      if (!mounted || generation != _generation) return;
      if (fieldPort != null) {
        verifyFieldRoute();
        fieldWitness?.dispose();
        fieldWitness = null;
      }
      final mapping = await showConversionMapping(
        context, info,
        waitForRouteCompletion: fieldPort != null,
        isCurrentSelection: fieldPort == null ? null : sourceCurrent,
      );
      if (!mounted || generation != _generation) return;
      if (mapping == null) {
        setState(() {
          _changingType = false;
          _conversionRevision++;
        });
        return;
      }
      if (fieldPort != null) {
        if (route == null) throw StateError('The editor route is missing.');
        fieldWitness = _OrdinaryNoteSaveRouteWitness(route);
        verifyFieldRoute();
      }
      final fields = _fields.map((field) => field.text).toList(growable: false);
      final tags = List<String>.of(_tags);
      final content = fieldPort != null
          ? await fieldPort.convertNoteWithFieldReceipt(
              prepared: prepared!, mapping: mapping, noteId: noteId, target: notetypeId,
              fields: fields, tags: tags, media: media, verifyRoute: verifyFieldRoute,
            )
          : prepared == null
          ? await typePort.changeExistingNoteType(
              original: original,
              mapping: mapping,
              noteId: noteId,
              newNotetypeId: notetypeId,
              fields: fields,
              tags: tags,
            )
          : await scopedPort!.convertDraftMediaNote(
              media: media!,
              prepared: prepared,
              mapping: mapping,
              noteId: noteId,
              target: notetypeId,
              fields: fields,
              tags: tags,
              isCurrent: isCurrent,
            );
      if (!mounted || generation != _generation) return;
      if (fieldPort != null && !isCurrent()) throw StateError('The editor changed.');
      _disposeFields();
      setState(() {
        _content = content;
        if (content.isImageOcclusion) _draftMedia = null;
        _fields = [
          for (final value in content.values)
            TextEditingController(text: value),
        ];
        _tags = List.of(content.tags);
        _changingType = false;
        if (_ordinaryEditor) _setExitBaseline();
        _bindDirtyFields();
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _changingType = false;
        _conversionRevision++;
        _saveError = AppLocalizations.of(context)!.noteEditorSaveError;
      });
    } finally {
      fieldWitness?.dispose();
    }
  }

  Future<void> _manageNoteTypes(String action) async {
    if (action == 'rename-core') {
      await _renameCoreNoteType();
      return;
    }
    final generation = _generation;
    if (_saving ||
        _changingType ||
        _insertingImage ||
        _committedRetryPending ||
        (_newNoteDraft == null &&
            _ordinaryDirty &&
            (action == 'remove' || action == 'restore'))) {
      return;
    }
    final port = widget.port;
    if (port is! NoteTypeManagementPort) return;
    final typePort = port as NoteTypeManagementPort;
    final notetypeId = _currentNoteTypeId;
    final originalOwner = _currentNoteTypeOwner;
    bool isCurrentEditor() =>
        mounted &&
        generation == _generation &&
        identical(widget.port, port) &&
        identical(_currentNoteTypeOwner, originalOwner) &&
        _currentNoteTypeId == notetypeId;
    final copyPort = switch (port) {
      CoreNoteTypeCopyPort capability => capability,
      _ => null,
    };
    if (action == 'copy-core' &&
        (notetypeId == null ||
            _copyTypeRequiresReopen ||
            copyPort?.canCopyCoreNoteType(originalOwner) != true)) {
      return;
    }
    List<NewNoteEditorNoteType>? copiedTypes;
    _invalidateDuplicateCheck();
    setState(() {
      _changingType = true;
      _saveError = null;
    });
    try {
      switch (action) {
        case 'add-basic':
          await typePort.addStockNoteType(cloze: false);
          break;
        case 'add-cloze':
          await typePort.addStockNoteType(cloze: true);
          break;
        case 'add-image-occlusion':
          await typePort.addImageOcclusionNoteType();
          break;
        case 'copy-core':
          final target = await copyPort!.prepareCoreNoteTypeCopy(
            owner: originalOwner,
            sourceId: notetypeId!,
            isCurrentEditor: isCurrentEditor,
          );
          if (!mounted) return;
          if (!isCurrentEditor()) return;
          final navigator = Navigator.of(context, rootNavigator: true);
          late final DialogRoute<List<NewNoteEditorNoteType>> route;
          route = DialogRoute<List<NewNoteEditorNoteType>>(
            context: context,
            barrierDismissible: false,
            themes: InheritedTheme.capture(from: context, to: navigator.context),
            builder: (_) => _CopyCoreNoteTypeDialog(
              target: target,
              onClose: (types) {
                if (isCurrentEditor() &&
                    identical(_copyDialog, route) &&
                    navigator.mounted &&
                    route.isActive) {
                  navigator.removeRoute(route, types);
                }
              },
              onUnconfirmed: () {
                if (isCurrentEditor()) {
                  setState(() => _copyTypeRequiresReopen = true);
                }
              },
            ),
          );
          _copyDialog = route;
          try {
            copiedTypes = await navigator.push(route);
          } finally {
            if (identical(_copyDialog, route)) _copyDialog = null;
          }
          if (!isCurrentEditor()) return;
          if (copiedTypes == null) {
            setState(() => _changingType = false);
            return;
          }
          break;
        case 'remove':
          if (notetypeId != null) await typePort.removeNoteType(notetypeId);
          break;
        case 'restore':
          if (notetypeId != null) await typePort.restoreNoteType(notetypeId);
          break;
      }
      if (!mounted || generation != _generation) return;
      final noteTypes = copiedTypes ?? await typePort.loadNoteTypes();
      if (!mounted || generation != _generation) return;
      final wasDirty = _ordinaryDirty;
      final refreshedContent =
          _newNoteDraft == null &&
              _resolvedNoteId != null &&
              (action == 'remove' || action == 'restore')
          ? await widget.port.loadNote(_resolvedNoteId!)
          : null;
      if (!mounted || generation != _generation) return;
      setState(() {
        if (_newNoteDraft != null) {
          _newNoteDraft = NewNoteEditorDraft(
            owner: _newNoteDraft!.owner,
            stickyFields: _newNoteDraft!.stickyFields,
            duplicateCheck: _newNoteDraft!.duplicateCheck,
            notetypeId: _newNoteDraft!.notetypeId,
            deckId: _newNoteDraft!.deckId,
            deckName: _newNoteDraft!.deckName,
            content: _newNoteDraft!.content,
            noteTypes: noteTypes,
            note: _newNoteDraft!.note,
            coreNote: _newNoteDraft!.coreNote,
            pendingImageOcclusionCreation:
                _newNoteDraft!.pendingImageOcclusionCreation,
          );
        }
        if (_content != null) {
          _content = NoteEditorContent(
            owner: refreshedContent?.owner ?? _content!.owner,
            labels: refreshedContent?.labels ?? _content!.labels,
            values: refreshedContent?.values ?? _content!.values,
            fieldInputLocales: refreshedContent == null
                ? _content!.fieldInputLocales
                : refreshedContent.fieldInputLocales,
            duplicateProvenance: refreshedContent == null
                ? _content!.duplicateProvenance
                : refreshedContent.duplicateProvenance,
            ordinarySave: refreshedContent == null
                ? _content!.ordinarySave
                : refreshedContent.ordinarySave,
            fieldStructure: refreshedContent == null
                ? _content!.fieldStructure
                : refreshedContent.fieldStructure,
            tags: refreshedContent?.tags ?? _content!.tags,
            availableTags:
                refreshedContent?.availableTags ?? _content!.availableTags,
            notetypeId: refreshedContent?.notetypeId ?? _content!.notetypeId,
            noteTypes: refreshedContent?.noteTypes ?? noteTypes,
            isCloze: refreshedContent?.isCloze ?? _content!.isCloze,
            isImageOcclusion:
                refreshedContent?.isImageOcclusion ??
                _content!.isImageOcclusion,
            imageFieldIndex:
                refreshedContent?.imageFieldIndex ?? _content!.imageFieldIndex,
          );
          if (refreshedContent != null) {
            _disposeFields();
            _fields = [
              for (final value in refreshedContent.values)
                TextEditingController(text: value),
            ];
            _tags = List.of(refreshedContent.tags);
            if (_ordinaryEditor) _setExitBaseline(preserveDirty: wasDirty);
            _bindDirtyFields();
          }
        }
        _changingType = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _changingType = false;
        _saveError = AppLocalizations.of(context)!.noteEditorSaveError;
      });
    } finally {
      if (mounted && generation == _generation) {
        _duplicateFieldsChanged(force: true);
      }
    }
  }

  Future<void> _renameCoreNoteType() async {
    if (_saving ||
        _changingType ||
        _insertingImage ||
        _pendingMask != null ||
        _committedRetryPending ||
        _renameTypeRequiresReopen) {
      return;
    }
    final port = widget.port;
    final provenance = _renameProvenance;
    final displayedName = _renameDisplayedName;
    final draft = _newNoteDraft;
    final originalContent = _content;
    final generation = _generation;
    final editorRoute = ModalRoute.of(context);
    if (port is! CoreNoteTypeRenamePort) return;
    final renamePort = port as CoreNoteTypeRenamePort;
    if (provenance == null ||
        displayedName == null ||
        originalContent == null ||
        !renamePort.canRenameCoreNoteType(provenance) ||
        editorRoute?.isCurrent != true) {
      return;
    }
    bool sameEditor() =>
        mounted &&
        generation == _generation &&
        identical(widget.port, port) &&
        identical(_newNoteDraft, draft) &&
        identical(_content, originalContent) &&
        editorRoute?.isActive == true;
    bool current() =>
        sameEditor() &&
        provenance.isCurrent() &&
        (_renameDialog == null
            ? editorRoute?.isCurrent == true
            : _renameDialog?.isCurrent == true);
    _invalidateDuplicateCheck();
    setState(() {
      _changingType = true;
      _saveError = null;
    });
    try {
      final target = await renamePort.prepareCoreNoteTypeRename(
        provenance: provenance,
        displayedName: displayedName,
        originalDraft: draft,
        isCurrentEditor: current,
      );
      if (!mounted || !current()) return;
      final navigator = Navigator.of(context, rootNavigator: true);
      late final DialogRoute<CoreNoteTypeRenameReceipt> route;
      route = DialogRoute<CoreNoteTypeRenameReceipt>(
        context: context,
        barrierDismissible: false,
        themes: InheritedTheme.capture(from: context, to: navigator.context),
        builder: (_) => _RenameCoreNoteTypeDialog(
          target: target,
          onClose: (receipt) {
            if (sameEditor() &&
                identical(_renameDialog, route) &&
                navigator.mounted &&
                route.isActive) {
              navigator.removeRoute(route, receipt);
            }
          },
          onUnconfirmed: () {
            if (sameEditor()) setState(() => _renameTypeRequiresReopen = true);
          },
        ),
      );
      _renameDialog = route;
      CoreNoteTypeRenameReceipt? receipt;
      try {
        receipt = await navigator.push(route);
      } finally {
        if (identical(_renameDialog, route)) _renameDialog = null;
      }
      final result = receipt;
      if (!sameEditor() || result == null) return;
      if (!current() ||
          result.id != provenance.notetypeId ||
          !result.advisory.provenance.matches(provenance)) {
        if (sameEditor()) {
          setState(() {
            _renameTypeRequiresReopen = true;
            _saveError = 'The rename receipt could not be applied to this editor. Reopen and check note types.';
          });
        }
        return;
      }
      NoteEditorContent withReceipt(NoteEditorContent content) =>
          NoteEditorContent(
            owner: content.owner,
            labels: content.labels,
            values: content.values,
            fieldInputLocales: content.fieldInputLocales,
            fieldInputIds: content.fieldInputIds,
            fieldInputLifecycle: content.fieldInputLifecycle,
            duplicateProvenance: result.advisory.provenance,
            ordinarySave: content.ordinarySave,
            fieldStructure: content.fieldStructure,
            tags: content.tags,
            availableTags: content.availableTags,
            notetypeId: content.notetypeId,
            isCloze: content.isCloze,
            isImageOcclusion: content.isImageOcclusion,
            imageFieldIndex: content.imageFieldIndex,
            noteTypes: result.noteTypes,
          );
      _unbindDuplicateCheck();
      setState(() {
        _content = withReceipt(originalContent);
        if (draft != null) {
          _newNoteDraft = NewNoteEditorDraft(
            owner: draft.owner,
            stickyFields: draft.stickyFields,
            duplicateCheck: result.advisory,
            notetypeId: draft.notetypeId,
            deckId: draft.deckId,
            deckName: draft.deckName,
            content: withReceipt(draft.content),
            noteTypes: result.noteTypes,
            note: draft.note,
            coreNote: draft.coreNote,
            pendingImageOcclusionCreation: draft.pendingImageOcclusionCreation,
          );
        }
      });
      _bindDuplicateCheck();
    } on CoreNoteTypeRenameException catch (error) {
      if (sameEditor()) {
        setState(
          () => _saveError = error.reason == CoreNoteTypeRenameError.unsupported
              ? 'Renaming is unavailable for this note type. Its existing field/template names or required-field metadata cannot be safely preserved.'
              : AppLocalizations.of(context)!.noteEditorSaveError,
        );
      }
    } on Object {
      if (sameEditor()) {
        setState(
          () => _saveError = AppLocalizations.of(context)!.noteEditorSaveError,
        );
      }
    } finally {
      if (mounted &&
          generation == _generation &&
          identical(widget.port, port)) {
        setState(() => _changingType = false);
        _duplicateFieldsChanged(force: true);
      }
    }
  }

  Future<void> _openCardTemplateEditor() async {
    final port = widget.port;
    final draft = _newNoteDraft;
    if (port is! CardTemplateEditorPort || draft == null) return;
    final templatePort = port as CardTemplateEditorPort;
    final generation = _generation;
    final refreshGeneration = ++_fieldInputRefreshGeneration;
    var attemptedRestore = false;
    _invalidateDuplicateCheck();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CardTemplateEditorScreen(
          port: templatePort,
          notetypeId: draft.notetypeId,
          onRestoreAttempted: (id) {
            if (id == draft.notetypeId) attemptedRestore = true;
          },
        ),
      ),
    );
    bool isCurrent(NewNoteEditorDraft expected) =>
        mounted &&
        generation == _generation &&
        refreshGeneration == _fieldInputRefreshGeneration &&
        identical(widget.port, port) &&
        identical(_newNoteDraft, expected) &&
        !_saving &&
        !_changingType &&
        !_insertingImage &&
        _content != null;
    if (!isCurrent(draft)) return;
    if (!attemptedRestore) {
      _duplicateFieldsChanged(force: true);
      return;
    }

    // A restore can have committed even when its readback failed. Drop stale
    // hints before a bounded read; never reload the draft or its live fields.
    NewNoteEditorDraft withHints(
      NewNoteEditorDraft current,
      List<Locale?>? hints,
    ) => current.copyWith(
      deckId: current.deckId,
      deckName: current.deckName,
      refreshedContent: current.content.withFieldInputLocales(hints),
    );
    final cleared = withHints(draft, null);
    setState(() {
      _newNoteDraft = cleared;
      _content = _content!.withFieldInputLocales(null);
    });
    if (port is! DraftFieldInputLocalePort) {
      _duplicateFieldsChanged(force: true);
      return;
    }
    try {
      final hints = await (port as DraftFieldInputLocalePort)
          .refreshDraftFieldInputLocales(draft)
          .timeout(const Duration(seconds: 2));
      if (!isCurrent(cleared) ||
          hints == null ||
          hints.length != draft.content.labels.length ||
          !listEquals(_content!.labels, draft.content.labels)) {
        return;
      }
      setState(() {
        _newNoteDraft = withHints(cleared, hints);
        _content = _content!.withFieldInputLocales(hints);
      });
    } catch (_) {
      // Metadata is unavailable or belongs to a replaced collection. Manual
      // note editing remains available, without claiming a stale hint.
    } finally {
      if (mounted && generation == _generation) {
        _duplicateFieldsChanged(force: true);
      }
    }
  }
}

final class _CopyCoreNoteTypeDialog extends StatefulWidget {
  const _CopyCoreNoteTypeDialog({
    required this.target,
    required this.onClose,
    required this.onUnconfirmed,
  });

  final CoreNoteTypeCopyTarget target;
  final ValueChanged<List<NewNoteEditorNoteType>?> onClose;
  final VoidCallback onUnconfirmed;

  @override
  State<_CopyCoreNoteTypeDialog> createState() => _CopyCoreNoteTypeDialogState();
}

final class _CopyCoreNoteTypeDialogState
    extends State<_CopyCoreNoteTypeDialog> {
  final _name = TextEditingController();
  bool _busy = false;
  CoreNoteTypeCopyError? _error;

  bool get _canRetry =>
      _error != CoreNoteTypeCopyError.unconfirmed &&
      _error != CoreNoteTypeCopyError.changed;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_canRetry) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final onClose = widget.onClose;
    final onUnconfirmed = widget.onUnconfirmed;
    try {
      final types = await widget.target.save(_name.text);
      onClose(types);
    } on CoreNoteTypeCopyException catch (error) {
      if (error.reason == CoreNoteTypeCopyError.unconfirmed) {
        onUnconfirmed();
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.reason;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = CoreNoteTypeCopyError.changed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final platform = MaterialLocalizations.of(context);
    // The copy-specific messages need their own translations. Do not reuse
    // duplicate-note or duplicate-deck errors for a different operation.
    final fieldError = switch (_error) {
      CoreNoteTypeCopyError.blank => strings.cardTemplateNameEmpty,
      CoreNoteTypeCopyError.duplicate => 'A note type with this name already exists.',
      _ => null,
    };
    final status = switch (_error) {
      CoreNoteTypeCopyError.changed =>
        'The source note type or collection changed. Reopen the editor.',
      CoreNoteTypeCopyError.unconfirmed =>
        'The copy may already exist. Close this editor and check note types '
            'before trying again.',
      _ => null,
    };
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text('${platform.copyButtonLabel}: ${widget.target.sourceName}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('note-type-copy-name'),
                controller: _name,
                enabled: !_busy && _canRetry,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: strings.newDeckName,
                  errorText: fieldError,
                ),
                onChanged: (_) {
                  if (_error != null && _canRetry) {
                    setState(() => _error = null);
                  }
                },
                onSubmitted: (_) => unawaited(_submit()),
              ),
              if (_busy) const LinearProgressIndicator(),
              if (status != null)
                Semantics(liveRegion: true, child: Text(status)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => widget.onClose(null),
            child: Text(
              _canRetry ? platform.cancelButtonLabel : platform.closeButtonLabel,
            ),
          ),
          FilledButton(
            key: const Key('note-type-copy-submit'),
            onPressed: _busy || !_canRetry ? null : _submit,
            child: Text(platform.copyButtonLabel),
          ),
        ],
      ),
    );
  }
}

final class _RenameCoreNoteTypeDialog extends StatefulWidget {
  const _RenameCoreNoteTypeDialog({
    required this.target,
    required this.onClose,
    required this.onUnconfirmed,
  });
  final CoreNoteTypeRenameTarget target;
  final ValueChanged<CoreNoteTypeRenameReceipt?> onClose;
  final VoidCallback onUnconfirmed;
  @override
  State<_RenameCoreNoteTypeDialog> createState() =>
      _RenameCoreNoteTypeDialogState();
}

final class _RenameCoreNoteTypeDialogState
    extends State<_RenameCoreNoteTypeDialog> {
  late final TextEditingController _name;
  bool _busy = false;
  CoreNoteTypeRenameError? _error;
  bool get _canRetry =>
      _error != CoreNoteTypeRenameError.changed &&
      _error != CoreNoteTypeRenameError.unsupported &&
      _error != CoreNoteTypeRenameError.unconfirmed;
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.target.sourceName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_canRetry) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final onClose = widget.onClose;
    final onUnconfirmed = widget.onUnconfirmed;
    try {
      final receipt = await widget.target.save(_name.text);
      onClose(receipt);
    } on CoreNoteTypeRenameException catch (error) {
      if (error.reason == CoreNoteTypeRenameError.unconfirmed) onUnconfirmed();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.reason;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = CoreNoteTypeRenameError.changed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final platform = MaterialLocalizations.of(context);
    final fieldError = switch (_error) {
      CoreNoteTypeRenameError.blank => strings.cardTemplateNameEmpty,
      CoreNoteTypeRenameError.duplicate =>
        'A note type with this name already exists.',
      _ => null,
    };
    final status = switch (_error) {
      CoreNoteTypeRenameError.changed =>
        'The source note type or collection changed. Reopen the editor.',
      CoreNoteTypeRenameError.unsupported =>
        'The current note type metadata cannot be safely preserved.',
      CoreNoteTypeRenameError.unconfirmed => 'The rename may already be committed. Close this editor and check note types before trying again.',
      _ => null,
    };
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text('${strings.rename}: ${widget.target.sourceName}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('note-type-rename-name'),
                controller: _name,
                enabled: !_busy && _canRetry,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: strings.newDeckName,
                  errorText: fieldError,
                ),
                onChanged: (_) {
                  if (_error != null && _canRetry) {
                    setState(() => _error = null);
                  }
                },
                onSubmitted: (_) => unawaited(_submit()),
              ),
              if (_busy) const LinearProgressIndicator(),
              if (status != null)
                Semantics(liveRegion: true, child: Text(status)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => widget.onClose(null),
            child: Text(
              _canRetry
                  ? platform.cancelButtonLabel
                  : platform.closeButtonLabel,
            ),
          ),
          FilledButton(
            key: const Key('note-type-rename-submit'),
            onPressed: _busy || !_canRetry ? null : _submit,
            child: Text(strings.rename),
          ),
        ],
      ),
    );
  }
}

final class _NewNoteDeckDialog extends StatefulWidget {
  const _NewNoteDeckDialog({required this.port});
  final NewNoteEditorPort port;

  @override
  State<_NewNoteDeckDialog> createState() => _NewNoteDeckDialogState();
}

final class _NewNoteDeckDialogState extends State<_NewNoteDeckDialog> {
  late Future<List<NewNoteEditorDeck>> _decks;
  final _filter = TextEditingController();

  @override
  void initState() {
    super.initState();
    _decks = widget.port.loadSelectableDecks();
  }

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _decks = widget.port.loadSelectableDecks();
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(strings.noteEditorChooseDeck),
      content: SizedBox(
        width: 480,
        height: 420,
        child: FutureBuilder<List<NewNoteEditorDeck>>(
          future: _decks,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.noteEditorDeckLoadError),
                  const SizedBox(height: 12),
                  TextButton(onPressed: _reload, child: Text(strings.tryAgain)),
                ],
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final decks = snapshot.data!;
            if (decks.isEmpty) return Text(strings.noteEditorNoDecks);
            final filter = _filter.text.trim().toLowerCase();
            final visible = decks
                .where((deck) => deck.name.toLowerCase().contains(filter))
                .toList(growable: false);
            return Column(
              children: [
                if (decks.length > 8)
                  TextField(
                    key: const Key('note-editor-deck-filter'),
                    controller: _filter,
                    decoration: InputDecoration(
                      labelText: strings.noteEditorFilterDecks,
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final deck in visible)
                        ListTile(
                          key: Key('note-editor-deck-${deck.id}'),
                          title: Text(deck.name.split('::').last),
                          subtitle: deck.name.contains('::')
                              ? Text(deck.name)
                              : null,
                          onTap: () => Navigator.pop(context, deck),
                        ),
                      if (visible.isEmpty)
                        ListTile(title: Text(strings.noteEditorNoDeckMatches)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.noteEditorCancel),
        ),
      ],
    );
  }
}

final class _NoteTagsDialog extends StatefulWidget {
  const _NoteTagsDialog({required this.selectedTags, required this.allTags});
  final List<String> selectedTags;
  final List<String> allTags;

  @override
  State<_NoteTagsDialog> createState() => _NoteTagsDialogState();
}

final class _NoteTagsDialogState extends State<_NoteTagsDialog> {
  late final List<String> _allTags;
  late List<String> _selected;
  final _filter = TextEditingController();

  bool _hasTag(Iterable<String> tags, String tag) =>
      tags.any((existing) => compareTag(existing, tag) == 0);

  @override
  void initState() {
    super.initState();
    _allTags = [];
    for (final tag in [...widget.allTags, ...widget.selectedTags]) {
      if (!_hasTag(_allTags, tag)) _allTags.add(tag);
    }
    _selected = List.of(widget.selectedTags);
  }

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  Future<void> _addTag() async {
    final strings = AppLocalizations.of(context)!;
    var input = '';
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.noteEditorAddTag),
        content: TextField(
          key: const Key('new-tag-name'),
          autofocus: true,
          decoration: InputDecoration(labelText: strings.noteEditorTagName),
          onChanged: (value) => input = value,
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings.noteEditorCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, input),
            child: Text(strings.noteEditorAdd),
          ),
        ],
      ),
    );
    if (!mounted || value == null) return;
    if (value.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.noteEditorEmptyTag)));
      return;
    }
    final normalized = value
        .split('::')
        .map(
          (part) => part.replaceAll(RegExp(r'[\s\u3000]+'), '').isEmpty
              ? 'blank'
              : part.replaceAll(RegExp(r'[\s\u3000]+'), ''),
        )
        .join('::');
    if (normalized.isEmpty ||
        _hasTag(_selected, normalized) ||
        _hasTag(_allTags, normalized)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.noteEditorDuplicateTag)));
      return;
    }
    setState(() {
      _allTags.add(normalized);
      _selected.add(normalized);
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final tags = TagsList(_allTags, _selected);
    tags.sort();
    final filter = _filter.text.trim().toLowerCase();
    final visible = tags.where((tag) {
      final folded = tag.toLowerCase();
      return filter.isEmpty ||
          folded.contains(filter) ||
          tags.any(
            (candidate) =>
                candidate.toLowerCase().startsWith('$folded::') &&
                candidate.toLowerCase().contains(filter),
          );
    }).toList();
    return AlertDialog(
      title: Text(strings.noteEditorEditTags),
      content: SizedBox(
        width: 480,
        height: 420,
        child: Column(
          children: [
            TextField(
              key: const Key('tag-filter'),
              controller: _filter,
              decoration: InputDecoration(
                labelText: strings.noteEditorFilterTags,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final tag in visible)
                    CheckboxListTile(
                      key: Key('tag-select-$tag'),
                      tristate: true,
                      value: tags.isChecked(tag)
                          ? true
                          : tags.isIndeterminate(tag)
                          ? null
                          : false,
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.only(
                        left: 16.0 * '::'.allMatches(tag).length,
                      ),
                      title: Text(tag.split('::').last),
                      subtitle: tag.contains('::') ? Text(tag) : null,
                      onChanged: (checked) => setState(() {
                        if (checked == true) {
                          tags.check(tag);
                        } else {
                          tags.uncheck(tag);
                        }
                        _selected = tags.copyOfCheckedTagList();
                      }),
                    ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _addTag,
                icon: const Icon(Icons.add),
                label: Text(strings.noteEditorAddTag),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.noteEditorCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            TagsList(_allTags, _selected).copyOfCheckedTagList(),
          ),
          child: Text(strings.noteEditorDone),
        ),
      ],
    );
  }
}

bool validMapping(List<int> indices, int count, int size) {
  final used = indices.where((i) => i >= 0);
  return indices.length == size &&
      indices.every((i) => i >= -1 && i < count) &&
      used.toSet().length == used.length;
}

Future<nt.ChangeNotetypeRequest?> showConversionMapping(
  BuildContext context,
  nt.ChangeNotetypeInfo info, {
  bool waitForRouteCompletion = false,
  bool Function()? isCurrentSelection,
}) async {
  final s = AppLocalizations.of(context)!;
  final input = nt.ChangeNotetypeRequest.fromBuffer(info.input.writeToBuffer());
  var accepted = false;
  var dispatched = false;
  var staleSelection = false;
  Widget body(BuildContext context, FieldConversionDialogScope<nt.ChangeNotetypeRequest>? scope) =>
      StatefulBuilder(
      builder: (context, update) {
        final dropped = <String>[];
        final controls = <Widget>[];
        var valid = true;
        void group(
          String title,
          List<String> old,
          List<String> next,
          List<int> selected,
        ) {
          controls.add(
            Text(title, style: Theme.of(context).textTheme.titleMedium),
          );
          valid = valid && validMapping(selected, old.length, next.length);
          for (final (i, name) in old.indexed) {
            if (!selected.contains(i)) dropped.add('$title · $name');
          }
          for (final (i, name) in next.indexed) {
            if (i >= selected.length) break;
            controls.add(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: scope == null
                  ? DropdownButtonFormField<int>(
                      key: ValueKey('$title-$i'),
                      initialValue: selected[i],
                      isExpanded: true,
                      decoration: InputDecoration(labelText: name),
                      items: [
                        DropdownMenuItem(value: -1, child: Text(s.mappingNone)),
                        for (final (j, label) in old.indexed)
                          DropdownMenuItem(value: j,
                            child: Text(label, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          update(() {
                            selected[i] = v;
                            accepted = false;
                          });
                        }
                      },
                    )
                  : scope.choice<int>(
                      key: ValueKey('$title-$i'),
                      label: name,
                      value: selected[i],
                      options: [(-1, s.mappingNone), ...old.indexed],
                      onChanged: (v) {
                        update(() {
                          selected[i] = v;
                          accepted = false;
                        });
                      },
                    ),
              ),
            );
          }
        }

        group(
          s.mappingFields,
          info.oldFieldNames,
          info.newFieldNames,
          input.newFields,
        );
        if (!input.isCloze) {
          group(
            s.mappingCards,
            info.oldTemplateNames,
            info.newTemplateNames,
            input.newTemplates,
          );
        }
        if (input.newFields.isEmpty || input.newFields.first < 0) valid = false;
        final risk = dropped.isNotEmpty || input.isCloze;
        return AlertDialog(
          scrollable: true,
          title: Text(s.noteEditorNoteType),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...controls,
                if (staleSelection)
                  const Text('The conversion changed. Cancel and reopen the editor.'),
                if (!valid)
                  Text(
                    s.mappingInvalid,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (risk)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: accepted,
                    onChanged: (v) => update(() => accepted = v ?? false),
                    title: Text(s.mappingLoss),
                    subtitle: Text(dropped.join('\n')),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: valid && (!risk || accepted) && !staleSelection
                  ? () {
                      if (dispatched) return;
                      if (scope != null) {
                        if (!scope.accept(input)) {
                          update(() => staleSelection = true);
                          return;
                        }
                      } else {
                        Navigator.pop(context, input);
                      }
                      dispatched = true;
                    }
                  : null,
              child: Text(s.noteEditorDone),
            ),
          ],
        );
      },
    );
  if (waitForRouteCompletion) {
    return showFieldConversionDialog<nt.ChangeNotetypeRequest>(
      context, sourceCurrent: isCurrentSelection ?? (() => false),
      builder: (context, scope) => body(context, scope),
    );
  }
  return showDialog<nt.ChangeNotetypeRequest>(context: context,
    builder: (context) => body(context, null),
  );
}
