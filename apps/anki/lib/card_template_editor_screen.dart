/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:html/parser.dart' as parser;

import 'template_issue.dart';

import 'package:anki_backend_models/anki_backend_models.dart'
    show FieldRenameProposal, FieldRenameSideProposal, FieldRenameTemplateSide,
        FieldRenameUnsupported;
import 'package:anki_dart/anki_dart.dart'
    show CardTemplateEditorEditTab, flipCardTemplateQA, newCardName;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';
import 'previewer_javascript.dart'
    show PreviewerScriptView, buildPreviewerScriptDocument;

/// A user-editable projection of one collection note type's card templates.
abstract interface class TemplateDeckPort {
  Future<Map<Int64, String>> templateDecks();
}

final class CardTemplateEditorTemplate {
  const CardTemplateEditorTemplate({
    required this.name,
    required this.question,
    required this.answer,
    this.sourceOrdinal,
    this.deck,
    this.browserQ,
    this.browserA,
  });

  final String name;
  final String question;
  final String answer;

  /// The template's original collection ordinal, kept stable across reordering.
  final int? sourceOrdinal;
  final Int64? deck;
  final String? browserQ, browserA;

  CardTemplateEditorTemplate copyWith({
    String? name,
    String? question,
    String? answer,
    int? sourceOrdinal,
    Int64? deck,
    String? browserQ,
    String? browserA,
  }) => CardTemplateEditorTemplate(
    name: name ?? this.name,
    question: question ?? this.question,
    answer: answer ?? this.answer,
    sourceOrdinal: sourceOrdinal ?? this.sourceOrdinal,
    deck: deck ?? this.deck,
    browserQ: browserQ ?? this.browserQ,
    browserA: browserA ?? this.browserA,
  );

  @override
  bool operator ==(Object other) =>
      other is CardTemplateEditorTemplate &&
      other.name == name &&
      other.question == question &&
      other.answer == answer &&
      other.sourceOrdinal == sourceOrdinal &&
      other.deck == deck &&
      other.browserQ == browserQ &&
      other.browserA == browserA;

  @override
  int get hashCode => Object.hash(
    name,
    question,
    answer,
    sourceOrdinal,
    deck,
    browserQ,
    browserA,
  );
}

/// Optional collection-bound capability for a read-only sort-field snapshot
/// and a separate checked mutation. Only admitted Core types expose it.
abstract interface class CardTemplateSortFieldPort {
  int get currentOrdinal;
  List<({int ordinal, String name})> get fields;
  bool get isCurrent;
  Future<CardTemplateEditorDocument> changeSortField(
    int ordinal,
    VoidCallback verifyRoute,
  );
}

abstract interface class CardTemplateCoreSortFieldPort
    implements CardTemplateSortFieldPort {
  Future<CardTemplateEditorDocument> changeSortFieldWithProgress(
    int ordinal,
    VoidCallback verifyRoute,
    void Function(String stage, int done, int total) progress,
    VoidCallback dispatching,
  );
}

/// A known refusal before the single Core mutation was attempted.
final class CardTemplateCoreSortRejected implements Exception {
  const CardTemplateCoreSortRejected(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The command may have committed. An explicit read-only reload is required.
final class CardTemplateCoreSortUnconfirmed implements Exception {
  const CardTemplateCoreSortUnconfirmed();
  @override
  String toString() =>
      'The sort field update could not be confirmed. Reload before retrying.';
}

/// A separate, owner-bound field-structure operation. Ordinary template
/// Save cannot authorize this mutation. The plan is held from the actual
/// captured source and must be checked again under the storage write lock.
abstract interface class CardTemplateFieldRenamePort {
  List<({int ordinal, Int64 id, String name})> get fields;
  bool get isCurrent;
  FieldRenameProposal plan(int ordinal, Int64 id, String newName);
  Future<CardTemplateEditorDocument> apply(
    FieldRenameProposal confirmed,
    VoidCallback verifyRoute,
  );
}

/// A committed or potentially committed rename without verified readback.
/// Only a fresh explicit read is safe; never repeat a previous confirmation.
final class CardTemplateFieldRenameUnconfirmed implements Exception {
  const CardTemplateFieldRenameUnconfirmed(this.cause);
  final Object cause;

  @override
  String toString() =>
      'The field rename could not be confirmed. Reload before retrying. $cause';
}

/// Immutable Core source receipt carried by the editor and its draft copies.
/// Successful saves return the confirmed document from the same open owner.
abstract interface class CardTemplateCoreSavePort {
  bool get isCurrent;
  Future<CardTemplateEditorDocument> save(
    CardTemplateEditorDocument edited,
    VoidCallback verifyRoute,
  );
}

final class CardTemplateCoreSaveUnconfirmed implements Exception {
  const CardTemplateCoreSaveUnconfirmed(this.cause);
  final Object cause;
  @override
  String toString() =>
      'The Core template save was attempted, but its result could not be '
      'confirmed. Reload the card templates before retrying. $cause';
}

/// Immutable source receipt for ordinary SQLite template editor saves.
/// The returned document belongs to the exact same collection owner.
abstract interface class CardTemplateSqliteSavePort {
  bool get isCurrent;
  Future<CardTemplateEditorDocument> save(
    CardTemplateEditorDocument edited,
    VoidCallback verifyRoute,
  );
  Future<CardTemplateEditorDocument> restoreStock(VoidCallback verifyRoute);
}

final class CardTemplateSqliteSaveUnconfirmed implements Exception {
  const CardTemplateSqliteSaveUnconfirmed(this.cause);
  final Object cause;
  @override
  String toString() =>
      'The template operation could not be confirmed. '
      'Reload the card templates before retrying. $cause';
}

/// Owner-bound, format-only capability for local non-IO Cloze types.
/// A save returns the exact same-owner readback, never a fresh route lookup.
abstract interface class CardTemplateClozeFormatPort {
  bool get isCurrent;
  Future<CardTemplateEditorDocument> saveFormats(
    CardTemplateEditorDocument edited,
    VoidCallback verifyRoute,
  );
  Future<CardTemplateEditorPreview> previewFormats(
    CardTemplateEditorDocument edited,
    int templateIndex,
    VoidCallback verifyRoute,
  );
}

final class CardTemplateClozeSaveUnconfirmed implements Exception {
  const CardTemplateClozeSaveUnconfirmed(this.cause);
  final Object cause;
  @override
  String toString() =>
      'The template save was attempted, but its result could not be confirmed. Reopen the editor before retrying. $cause';
}

/// The source template values displayed and edited by the Flutter surface.
final class CardTemplateEditorDocument {
  CardTemplateEditorDocument({
    required this.notetypeId,
    required this.notetypeName,
    required this.styling,
    required List<CardTemplateEditorTemplate> templates,
    List<String> fieldNames = const [],
    this.sortField,
    this.fieldRename,
    this.coreSave,
    this.sqliteSave,
    this.canInsertClozeFields = false,
    this.clozeFormat,
    this.canManageTemplates = true,
    this.isCloze = false,
    this.canRestoreStock = false,
  }) : templates = List.unmodifiable(templates),
       fieldNames = List.unmodifiable(fieldNames);

  final Int64 notetypeId;
  final String notetypeName;
  final String styling;
  final List<CardTemplateEditorTemplate> templates;
  final List<String> fieldNames;
  final CardTemplateSortFieldPort? sortField;
  final CardTemplateFieldRenamePort? fieldRename;
  final CardTemplateCoreSavePort? coreSave;
  final CardTemplateSqliteSavePort? sqliteSave;
  final bool canInsertClozeFields;
  final CardTemplateClozeFormatPort? clozeFormat;
  final bool canManageTemplates;
  final bool isCloze;
  final bool canRestoreStock;

  CardTemplateEditorDocument copyWith({
    String? styling,
    List<CardTemplateEditorTemplate>? templates,
    bool? canManageTemplates,
    List<String>? fieldNames,
    bool? canRestoreStock,
  }) => CardTemplateEditorDocument(
    notetypeId: notetypeId,
    notetypeName: notetypeName,
    styling: styling ?? this.styling,
    templates: templates ?? this.templates,
    canManageTemplates: canManageTemplates ?? this.canManageTemplates,
    isCloze: isCloze,
    canRestoreStock: canRestoreStock ?? this.canRestoreStock,
    fieldNames: fieldNames ?? this.fieldNames,
    sortField: sortField,
    fieldRename: fieldRename,
    coreSave: coreSave,
    sqliteSave: sqliteSave,
    canInsertClozeFields: canInsertClozeFields,
    clozeFormat: clozeFormat,
  );

  bool hasSameValues(CardTemplateEditorDocument other) =>
      notetypeId == other.notetypeId &&
      notetypeName == other.notetypeName &&
      styling == other.styling &&
      templates.length == other.templates.length &&
      canManageTemplates == other.canManageTemplates &&
      canInsertClozeFields == other.canInsertClozeFields &&
      canRestoreStock == other.canRestoreStock &&
      sortField?.currentOrdinal == other.sortField?.currentOrdinal &&
      fieldNames.length == other.fieldNames.length &&
      List.generate(
        fieldNames.length,
        (index) => fieldNames[index] == other.fieldNames[index],
      ).every((same) => same) &&
      List.generate(
        templates.length,
        (index) => templates[index] == other.templates[index],
      ).every((same) => same);
}

final class CardTemplateEditorPreview {
  const CardTemplateEditorPreview({
    required this.question,
    required this.answer,
    this.cardNumber = 1,
    required this.styling,
  });

  final String question;
  final String answer;
  final int cardNumber;
  final String styling;
}

/// Collection routing boundary for reading and saving a card template draft.
abstract interface class CardTemplateEditorPort {
  bool get canSave;
  String? get saveUnavailableMessage;

  /// Returns persisted templates with their current ordinals in collection order.
  Future<CardTemplateEditorDocument> loadNotetypeTemplates(Int64 notetypeId);

  /// Completes only after collection persistence and undo tracking complete.
  Future<void> saveNotetypeTemplates(CardTemplateEditorDocument edited);

  Future<CardTemplateEditorPreview> previewNotetypeTemplate(
    CardTemplateEditorDocument edited,
    int templateIndex,
  );

  Future<void> restoreNotetypeToStock(Int64 notetypeId);
}

/// A bounded Flutter editor for question, answer and styling template text.
///
/// Collection operations remain behind [port]; this widget never reports a
/// save until that operation completes successfully.
final class CardTemplateEditorScreen extends StatefulWidget {
  const CardTemplateEditorScreen({
    required this.port,
    required this.notetypeId,
    this.onClose,
    this.onRestoreAttempted,
    super.key,
  });

  final CardTemplateEditorPort port;
  final Int64 notetypeId;
  final VoidCallback? onClose;
  // Notify the caller only when an actual restore is about to be attempted.
  final ValueChanged<Int64>? onRestoreAttempted;

  @override
  State<CardTemplateEditorScreen> createState() =>
      _CardTemplateEditorScreenState();
}

final class _FieldInsertMenuRoute {
  ModalRoute<dynamic>? route;
  NavigatorState? navigator;
  bool inconsistent = false;
  void record(ModalRoute<dynamic>? value, ModalRoute<dynamic>? editorRoute) {
    if (value == null ||
        identical(value, editorRoute) ||
        (route != null && !identical(route, value))) {
      inconsistent = true;
      return;
    }
    route = value;
    navigator = value.navigator;
  }
}

typedef _FieldInsertReceipt = ({
  int token,
  int generation,
  int viewRevision,
  CardTemplateEditorDocument document,
  CardTemplateEditorPort port,
  Int64 type,
  CardTemplateEditorEditTab view,
  int index,
  TextEditingValue text,
  ModalRoute<dynamic>? route,
  _FieldInsertMenuRoute popup,
});

/// Evidence for just one already-confirmed Core sort. A route that stops
/// being current cannot make the old confirmation current again on return.
/// Listen to transition notifications as well as the inherited ModalRoute
/// status (including routes that do not drive a secondary animation).
final class _CoreSortRouteWitness {
  _CoreSortRouteWitness(this.route)
      : _animation=route.animation,
        _secondary=route.secondaryAnimation {
    _animation?.addStatusListener(_status);
    _secondary?.addStatusListener(_status);
    _secondary?.addListener(_observe);
    _observe();
  }
  final ModalRoute<dynamic> route;
  final Animation<double>? _animation;
  final Animation<double>? _secondary;
  bool _valid=true;
  bool _disposed=false;

  void _status(AnimationStatus _) => _observe();

  void _observe() {
    if(_disposed||!_valid){
      return;
    }
    final animation=_animation;
    final secondary=_secondary;
    if(!route.isCurrent||
        (animation!=null&&animation.status!=AnimationStatus.completed)||
        (secondary!=null&&(secondary.status!=AnimationStatus.dismissed||
            secondary.value!=0))){
      _valid=false;
    }
  }

  void dependencyChanged(ModalRoute<dynamic>? actual,bool? current) {
    if(!identical(actual,route)||current!=true){
      _valid=false;
    }
    _observe();
  }

  bool get current {
    _observe();
    return _valid&&!_disposed;
  }

  void dispose(){
    if(_disposed){
      return;
    }
    _disposed=true;
    _valid=false;
    _animation?.removeStatusListener(_status);
    _secondary?.removeStatusListener(_status);
    _secondary?.removeListener(_observe);
  }
}

final class _CardTemplateEditorScreenState
    extends State<CardTemplateEditorScreen> {
  CardTemplateEditorDocument? _original;
  CardTemplateEditorDocument? _edited;
  CardTemplateEditorEditTab _view = CardTemplateEditorEditTab.FRONT;
  int _templateIndex = 0;
  bool _loading = true;
  bool _saving = false;
  Object? _coreSaveOperation;
  Object? _sqliteSaveOperation;
  _CoreSortRouteWitness? _sqliteSaveWitness;
  Object? _fieldRenameOperation;
  _CoreSortRouteWitness? _fieldRenameWitness;
  Object? _coreSortOperation;
  _CoreSortRouteWitness? _coreSortWitness;
  bool _coreSortCancelled = false;
  bool _coreSortDispatching = false;
  ({String stage, int done, int total})? _coreSortProgress;
  bool _saveReadbackFailed = false;
  String? _error;
  String? _savedMessage;
  late CardTemplateEditorPort _activePort;
  late Int64 _activeNotetypeId;
  int _loadGeneration = 0;
  int _fieldInsertNonce = 0;
  int _fieldInsertViewRevision = 0;
  _FieldInsertReceipt? _fieldInsertReceipt;
  bool _targetChangePending = false;
  bool _live = false;
  final _focus = FocusNode();
  final _fieldAnchor = GlobalKey();
  final _text = TextEditingController();

  bool get _dirty => _original != null && !_original!.hasSameValues(_edited!);

  @override
  void initState() {
    super.initState();
    _activePort = widget.port;
    _activeNotetypeId = widget.notetypeId;
    _load();
  }

  @override
  void didUpdateWidget(covariant CardTemplateEditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.port == widget.port &&
        oldWidget.notetypeId == widget.notetypeId) {
      return;
    }
    if (_dirty) {
      setState(() => _targetChangePending = true);
      return;
    }
    _activePort = widget.port;
    _activeNotetypeId = widget.notetypeId;
    _targetChangePending = false;
    _load();
  }

  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    _fieldRenameWitness?.dependencyChanged(
      ModalRoute.of(context), ModalRoute.isCurrentOf(context),
    );
    final sqliteWitness = _sqliteSaveWitness;
    if (sqliteWitness != null) {
      sqliteWitness.dependencyChanged(
        ModalRoute.of(context), ModalRoute.isCurrentOf(context),
      );
    }
    final witness=_coreSortWitness;
    if(witness!=null){
      witness.dependencyChanged(ModalRoute.of(context),ModalRoute.isCurrentOf(context));
    }
  }

  @override
  void dispose() {
    _sqliteSaveWitness?.dispose();
    _sqliteSaveWitness = null;
    _fieldRenameWitness?.dispose();
    _fieldRenameWitness = null;
    _coreSortWitness?.dispose();
    _coreSortWitness=null;
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _sqliteSaveOperation = null;
    _sqliteSaveWitness?.dispose();
    _sqliteSaveWitness = null;
    _coreSaveOperation = null;
    _fieldRenameOperation = null;
    _fieldRenameWitness?.dispose();
    _fieldRenameWitness = null;
    _coreSortOperation = null;
    _coreSortWitness?.dispose();
    _coreSortWitness=null;
    _coreSortCancelled = false;
    _coreSortDispatching = false;
    _coreSortProgress = null;
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _saveReadbackFailed = false;
      _error = null;
      _savedMessage = null;
      _original = null;
      _edited = null;
    });
    try {
      final document = await _activePort.loadNotetypeTemplates(
        _activeNotetypeId,
      );
      if (!mounted || generation != _loadGeneration) return;
      _original = document;
      _edited = document;
      _templateIndex = 0;
      _view = CardTemplateEditorEditTab.FRONT;
      _syncText();
      setState(() {
        _loading = false;
        _saving = false;
      });
    } on Object catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _saving = false;
        _error = error.toString();
      });
    }
  }

  void _syncText({bool preserveUnchanged = false}) {
    final document = _edited;
    if (document == null) return;
    final value = switch (_view) {
      CardTemplateEditorEditTab.FRONT =>
        document.templates.isEmpty
            ? ''
            : document.templates[_templateIndex].question,
      CardTemplateEditorEditTab.BACK =>
        document.templates.isEmpty
            ? ''
            : document.templates[_templateIndex].answer,
      CardTemplateEditorEditTab.STYLING => document.styling,
    };
    if (preserveUnchanged && _text.text == value) return;
    _text.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  void _selectView(CardTemplateEditorEditTab view) {
    if (_view == view) return;
    setState(() {
      ++_fieldInsertViewRevision;
      _view = view;
      _error = null;
      _savedMessage = null;
      _syncText();
    });
  }

  void _selectTemplate(int index) {
    if (index == _templateIndex) return;
    setState(() {
      ++_fieldInsertViewRevision;
      _templateIndex = index;
      _error = null;
      _savedMessage = null;
      _syncText();
    });
  }

  void _updateText(String value) {
    final document = _edited!;
    if (_view == CardTemplateEditorEditTab.STYLING) {
      setState(() {
        _edited = document.copyWith(styling: value);
        _error = null;
        _savedMessage = null;
      });
      return;
    }
    final templates = List<CardTemplateEditorTemplate>.of(document.templates);
    templates[_templateIndex] = switch (_view) {
      CardTemplateEditorEditTab.FRONT => templates[_templateIndex].copyWith(
        question: value,
      ),
      CardTemplateEditorEditTab.BACK => templates[_templateIndex].copyWith(
        answer: value,
      ),
      CardTemplateEditorEditTab.STYLING => throw StateError('unreachable'),
    };
    setState(() {
      _edited = document.copyWith(templates: templates);
      _error = null;
      _savedMessage = null;
    });
  }

  void _addTemplate(AppLocalizations strings) {
    final document = _edited!;
    if (!document.canManageTemplates || document.templates.isEmpty) return;
    final source = document.templates[_templateIndex];
    var question = source.question;
    var answer = source.answer;
    if (document.templates.length == 1) {
      flipCardTemplateQA(
        question: source.question,
        answer: source.answer,
        setQuestion: (value) => question = value,
        setAnswer: (value) => answer = value,
      );
    }
    final name = newCardName(
      templateCount: document.templates.length,
      existingNames: document.templates.map((template) => template.name),
      localizeName: (number) => '${strings.cardTemplate} $number',
    );
    final templates = List<CardTemplateEditorTemplate>.of(document.templates)
      ..add(
        CardTemplateEditorTemplate(
          name: name,
          question: question,
          answer: answer,
        ),
      );
    setState(() {
      _edited = document.copyWith(templates: templates);
      _templateIndex = templates.length - 1;
      _error = null;
      _savedMessage = null;
      _syncText();
    });
  }

  Future<void> _renameTemplate(AppLocalizations strings) async {
    final document = _edited!;
    if (_saving || !document.canManageTemplates || document.templates.isEmpty) {
      return;
    }
    final selectedIndex = _templateIndex;
    final template = document.templates[selectedIndex];
    var draft = template.name;
    String? validationError;
    StateSetter? updateDialog;
    BuildContext? dialogContext;

    void submit() {
      final candidate = draft.trim();
      final sameName = candidate.toLowerCase() == template.name.trim().toLowerCase();
      final duplicate = document.templates.indexed.any(
        (entry) =>
            entry.$1 != selectedIndex &&
            entry.$2.name.trim().toLowerCase() == candidate.toLowerCase(),
      );
      final error = candidate.isEmpty
          ? strings.cardTemplateNameEmpty
          : sameName
          ? strings.cardTemplateNameSame
          : duplicate
          ? strings.cardTemplateNameExists
          : null;
      if (error != null) {
        updateDialog?.call(() => validationError = error);
        return;
      }
      Navigator.pop(dialogContext!, candidate);
    }

    final accepted = await showDialog<String>(
      context: context,
      builder: (builderContext) {
        dialogContext = builderContext;
        return StatefulBuilder(
          builder: (context, setState) {
            updateDialog = setState;
            return AlertDialog(
              title: Text(strings.rename),
              content: TextFormField(
                key: const Key('card-template-rename-name'),
                initialValue: template.name,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: strings.cardTemplate,
                  errorText: validationError,
                ),
                onChanged: (value) {
                  draft = value;
                  if (validationError != null) {
                    setState(() => validationError = null);
                  }
                },
                onFieldSubmitted: (_) => submit(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(builderContext),
                  child: Text(
                    MaterialLocalizations.of(context).cancelButtonLabel,
                  ),
                ),
                FilledButton(
                  key: const Key('card-template-rename-confirm'),
                  onPressed: submit,
                  child: Text(strings.rename),
                ),
              ],
            );
          },
        );
      },
    );
    if (!mounted || accepted == null ||
        !identical(_edited, document) ||
        selectedIndex >= _edited!.templates.length ||
        !identical(_edited!.templates[selectedIndex], template)) {
      return;
    }
    final templates = List<CardTemplateEditorTemplate>.of(document.templates);
    templates[selectedIndex] = template.copyWith(name: accepted);
    setState(() {
      _edited = document.copyWith(templates: templates);
      _error = null;
      _savedMessage = null;
    });
  }

  void _removeTemplate() {
    final document = _edited!;
    if (!document.canManageTemplates || document.templates.length < 2) return;
    final templates = List<CardTemplateEditorTemplate>.of(document.templates)
      ..removeAt(_templateIndex);
    setState(() {
      _edited = document.copyWith(templates: templates);
      _templateIndex = _templateIndex.clamp(0, templates.length - 1);
      _error = null;
      _savedMessage = null;
      _syncText();
    });
  }

  void _moveTemplate(int offset) {
    final document = _edited!;
    final destination = _templateIndex + offset;
    if (!document.canManageTemplates ||
        destination < 0 ||
        destination >= document.templates.length) {
      return;
    }
    final templates = List<CardTemplateEditorTemplate>.of(document.templates);
    final selected = templates.removeAt(_templateIndex);
    templates.insert(destination, selected);
    setState(() {
      _edited = document.copyWith(templates: templates);
      _templateIndex = destination;
      _error = null;
      _savedMessage = null;
      _syncText();
    });
  }

  bool _locateIssue({int? sample, bool currentOnly = false}) {
    for (final (index, t) in _edited!.templates.indexed) {
      if (currentOnly && index != _templateIndex) continue;
      for (final (view, text) in [
        (CardTemplateEditorEditTab.FRONT, t.question),
        (CardTemplateEditorEditTab.BACK, t.answer),
      ]) {
        final issue = templateIssue(
          text,
          _edited!.fieldNames,
          _edited!.isCloze ? sample : index + 1,
        );
        if (issue == null) continue;
        setState(() {
          _templateIndex = index;
          _view = view;
          _syncText();
          _text.selection = TextSelection(
            baseOffset: issue.start,
            extentOffset: issue.end,
          );
          _error = AppLocalizations.of(context)!.templateSyntax;
          _savedMessage = null;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final anchor = _fieldAnchor.currentContext;
          if (!mounted || anchor == null || _text.text != text) return;
          Scrollable.ensureVisible(anchor, alignment: 0.25);
          _focus.requestFocus();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_focus.hasFocus || _text.text != text) return;
            _focus.context
                ?.findAncestorStateOfType<EditableTextState>()
                ?.bringIntoView(_text.selection.extent);
          });
        });
        return true;
      }
    }
    return false;
  }

  Future<void> _save() async {
    if (_saving ||
        _saveReadbackFailed ||
        !_activePort.canSave ||
        !_dirty ||
        _locateIssue()) {
      return;
    }
    final draft = _edited!;
    if (draft.coreSave case final core?) {
      await _saveCore(draft, core);
      return;
    }
    if (draft.clozeFormat == null && draft.sqliteSave != null) {
      await _saveSqlite(draft, draft.sqliteSave!);
      return;
    }
    if (!_clozeOwnerCurrent(draft)) {
      setState(
        () => _error = 'The collection changed. Reopen the template editor.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _savedMessage = null;
    });
    var writeCompleted = false;
    try {
      final edited = _edited!;
      final retained = edited.templates.map((t) => t.sourceOrdinal).toSet();
      final removed = _original!.templates
          .where(
            (t) =>
                t.sourceOrdinal != null && !retained.contains(t.sourceOrdinal),
          )
          .map((t) => t.name)
          .toList();
      if (removed.isNotEmpty) {
        final strings = AppLocalizations.of(context)!;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            scrollable: true,
            title: Text(strings.mappingCards),
            content: Text([...removed, '', strings.mappingLoss].join('\n')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(strings.save),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (confirmed != true) {
          setState(() => _saving = false);
          return;
        }
      }
      final access = edited.clozeFormat;
      final CardTemplateEditorDocument refreshed;
      if (access == null) {
        await _activePort.saveNotetypeTemplates(edited);
        writeCompleted = true;
        if (!mounted) return;
        refreshed = await _activePort.loadNotetypeTemplates(edited.notetypeId);
      } else {
        final port = _activePort;
        final generation = _loadGeneration;
        void verifyRoute() {
          if (!mounted ||
              !identical(edited, _edited) ||
              !identical(port, _activePort) ||
              !identical(port, widget.port) ||
              edited.notetypeId != widget.notetypeId ||
              generation != _loadGeneration ||
              _targetChangePending ||
              !_saving ||
              !access.isCurrent) {
            throw StateError('The template editor collection changed');
          }
        }

        verifyRoute();
        refreshed = await access.saveFormats(edited, verifyRoute);
        writeCompleted = true;
        if (!mounted) return;
        verifyRoute();
      }
      if (!mounted) return;
      if (refreshed.notetypeId != edited.notetypeId ||
          refreshed.templates.length != edited.templates.length) {
        throw StateError(
          'The saved card template list did not match the draft.',
        );
      }
      // The write uses original ordinals to identify existing cards. The
      // readback uses destination ordinals after additions, moves or deletions.
      for (final (index, actual) in refreshed.templates.indexed) {
        final expected = edited.templates[index];
        if (actual.name.trim() != expected.name.trim() ||
            actual.sourceOrdinal != index) {
          throw StateError(
            'The saved card template did not match the requested name or position.',
          );
        }
      }
      setState(() {
        _original = refreshed;
        _edited = refreshed;
        _syncText(preserveUnchanged: true);
        _saving = false;
        _savedMessage = AppLocalizations.of(context)!.cardTemplateSaved;
      });
      if (_targetChangePending && mounted) {
        _activePort = widget.port;
        _activeNotetypeId = widget.notetypeId;
        _targetChangePending = false;
        await _load();
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveReadbackFailed =
            writeCompleted || error is CardTemplateClozeSaveUnconfirmed;
        // A completed write may have changed card ordinals. Require a fresh
        // collection load instead of letting Save replay the old draft mapping.
        _error = writeCompleted
            ? 'The save completed, but its result could not be confirmed. '
                  'Reload the card templates before making more changes.\n$error'
            : error.toString();
      });
    }
  }

  Future<void> _saveSqlite(
    CardTemplateEditorDocument edited,
    CardTemplateSqliteSavePort access,
  ) async {
    final original = _original!;
    final port = _activePort;
    final id = _activeNotetypeId;
    final generation = _loadGeneration;
    final route = ModalRoute.of(context);
    final operation = Object();
    _CoreSortRouteWitness? witness;
    bool sameOperation() =>
        mounted &&
        identical(_sqliteSaveOperation, operation) &&
        generation == _loadGeneration &&
        identical(port, _activePort) &&
        _activeNotetypeId == id &&
        identical(original, _original) &&
        identical(edited, _edited);
    bool sameVisibleTarget() =>
        sameOperation() &&
        identical(port, widget.port) &&
        widget.notetypeId == id &&
        edited.notetypeId == id &&
        !_targetChangePending &&
        identical(route, ModalRoute.of(context)) &&
        route?.isCurrent == true;
    bool routeCurrent() =>
        sameVisibleTarget() && (witness?.current ?? true);
    void verifyRoute() {
      if (!routeCurrent() || !_saving || !access.isCurrent) {
        throw StateError('The template editor collection changed.');
      }
    }

    _sqliteSaveOperation = operation;
    setState(() {
      _saving = true;
      _error = null;
      _savedMessage = null;
    });
    try {
      verifyRoute();
      final retained = edited.templates.map((t) => t.sourceOrdinal).toSet();
      final removed = original.templates
          .where((t) =>
              t.sourceOrdinal != null && !retained.contains(t.sourceOrdinal))
          .map((t) => t.name)
          .toList();
      if (removed.isNotEmpty) {
        final strings = AppLocalizations.of(context)!;
        final dialog = DialogRoute<bool>(
          context: context,
          builder: (c) => AlertDialog(
            scrollable: true,
            title: Text(strings.mappingCards),
            content: Text([...removed, '', strings.mappingLoss].join('\n')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(strings.save),
              ),
            ],
          ),
        );
        final confirmed = await Navigator.of(context).push(dialog);
        await dialog.completed;
        if (confirmed != true || !sameOperation()) return;
      }
      if (!mounted) return;
      verifyRoute();
      final confirmedRoute = ModalRoute.of(context);
      if (confirmedRoute == null ||
          !identical(confirmedRoute, route) ||
          ModalRoute.isCurrentOf(context) != true) {
        throw StateError('The template editor route changed.');
      }
      // A real cover after confirmation consumes this operation permanently.
      // The confirmation dialog's own completed exit is not such a cover.
      final routeWitness = _CoreSortRouteWitness(confirmedRoute);
      witness = routeWitness;
      _sqliteSaveWitness = routeWitness;
      verifyRoute();
      final refreshed = await access.save(edited, verifyRoute);
      if (!routeCurrent()) {
        if (sameOperation()) {
          setState(() {
            _saveReadbackFailed = true;
            _error = 'The template editor changed. Reload before saving again.';
          });
        }
        return;
      }
      if (refreshed.notetypeId != id ||
          refreshed.sqliteSave?.isCurrent != true ||
          refreshed.templates.length != edited.templates.length ||
          refreshed.templates.indexed.any((entry) =>
              entry.$2.sourceOrdinal != entry.$1 ||
              entry.$2.name.trim() != edited.templates[entry.$1].name.trim())) {
        throw const CardTemplateSqliteSaveUnconfirmed(
          'The saved card template list did not match the draft.',
        );
      }
      setState(() {
        _original = refreshed;
        _edited = refreshed;
        _syncText(preserveUnchanged: true);
        _saving = false;
        _savedMessage = AppLocalizations.of(context)!.cardTemplateSaved;
      });
    } on Object catch (error) {
      if (!sameOperation()) return;
      final uncertain = error is CardTemplateSqliteSaveUnconfirmed;
      // A known pre-write refusal keeps the actual dirty draft visible. A
      // covered route cannot reauthorize its old operation on return.
      if (sameVisibleTarget()) {
        setState(() {
          _saveReadbackFailed = uncertain;
          _error = error.toString();
        });
      } else if (uncertain) {
        setState(() {
          _saveReadbackFailed = true;
          if (identical(port, widget.port) && widget.notetypeId == id) {
            _error = error.toString();
          }
        });
      } else {
        // If the same route is still mounted but covered, only record the
        // refusal for that draft. Never replace a newly requested target.
        if (identical(port, widget.port) && widget.notetypeId == id) {
          setState(() => _error = error.toString());
        }
      }
    } finally {
      witness?.dispose();
      if (identical(_sqliteSaveWitness, witness)) {
        _sqliteSaveWitness = null;
      }
      if (mounted && identical(_sqliteSaveOperation, operation)) {
        _sqliteSaveOperation = null;
        if (_saving) setState(() => _saving = false);
        if (_targetChangePending && _saveReadbackFailed &&
            (!identical(port, widget.port) || widget.notetypeId != id)) {
          _activePort = widget.port;
          _activeNotetypeId = widget.notetypeId;
          _targetChangePending = false;
          await _load();
        }
      }
    }
  }

  Future<void> _saveCore(
    CardTemplateEditorDocument edited,
    CardTemplateCoreSavePort access,
  ) async {
    // Capture the displayed source, draft, route and target before the
    // destructive confirmation can yield to a different editor.
    final original = _original!;
    final port = _activePort;
    final id = _activeNotetypeId;
    final generation = _loadGeneration;
    final route = ModalRoute.of(context);
    final operation = Object();
    bool sameOperation() =>
        mounted &&
        identical(_coreSaveOperation, operation) &&
        generation == _loadGeneration &&
        identical(port, _activePort) &&
        _activeNotetypeId == id &&
        identical(original, _original) &&
        identical(edited, _edited);
    bool differentTarget() =>
        !identical(port, widget.port) || widget.notetypeId != id;
    bool routeCurrent() =>
        sameOperation() &&
        identical(port, widget.port) &&
        widget.notetypeId == id &&
        edited.notetypeId == id &&
        !_targetChangePending &&
        identical(route, ModalRoute.of(context)) &&
        route?.isCurrent == true;
    void verifyRoute() {
      if (!routeCurrent() || !_saving || !access.isCurrent) {
        throw StateError('The template editor collection changed');
      }
    }

    _coreSaveOperation = operation;
    setState(() {
      _saving = true;
      _error = null;
      _savedMessage = null;
    });
    try {
      verifyRoute();
      final retained = edited.templates.map((t) => t.sourceOrdinal).toSet();
      final removed = original.templates
          .where(
            (t) =>
                t.sourceOrdinal != null && !retained.contains(t.sourceOrdinal),
          )
          .map((t) => t.name)
          .toList();
      if (removed.isNotEmpty) {
        final strings = AppLocalizations.of(context)!;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            scrollable: true,
            title: Text(strings.mappingCards),
            content: Text([...removed, '', strings.mappingLoss].join('\n')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(strings.save),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
      }
      verifyRoute();
      final refreshed = await access.save(edited, verifyRoute);
      // The old receipt is consumed on success. Validate the returned
      // receipt rather than the consumed one.
      if (!routeCurrent()) {
        if (sameOperation()) {
          setState(() {
            _saveReadbackFailed = true;
            if (!differentTarget()) {
              _error = 'The template editor changed. Reload before saving again.';
            }
          });
        }
        return;
      }
      if (refreshed.notetypeId != id ||
          refreshed.coreSave?.isCurrent != true ||
          refreshed.templates.length != edited.templates.length ||
          refreshed.templates.indexed.any(
            (entry) =>
                entry.$2.sourceOrdinal != entry.$1 ||
                entry.$2.name.trim() != edited.templates[entry.$1].name.trim(),
          )) {
        throw const CardTemplateCoreSaveUnconfirmed(
          'The saved card template list did not match the draft.',
        );
      }
      setState(() {
        _original = refreshed;
        _edited = refreshed;
        _syncText(preserveUnchanged: true);
        _saving = false;
        _savedMessage = AppLocalizations.of(context)!.cardTemplateSaved;
      });
    } on Object catch (error) {
      if (!sameOperation()) return;
      if (routeCurrent()) {
        setState(() {
          _saveReadbackFailed =
              error is CardTemplateCoreSaveUnconfirmed || !access.isCurrent;
          _error = error.toString();
        });
      } else if (error is CardTemplateCoreSaveUnconfirmed) {
        // The old dirty draft cannot be replayed. Do not show a save result
        // for the newly requested target.
        setState(() {
          _saveReadbackFailed = true;
          if (!differentTarget()) {
            _error = error.toString();
          }
        });
      }
    } finally {
      if (mounted && identical(_coreSaveOperation, operation)) {
        _coreSaveOperation = null;
        if (_saving) setState(() => _saving = false);
        // A target changed while a write was unconfirmed. The old receipt is
        // invalid; load only the newly requested target, without replay.
        if (_targetChangePending && _saveReadbackFailed && differentTarget()) {
          _activePort = widget.port;
          _activeNotetypeId = widget.notetypeId;
          _targetChangePending = false;
          await _load();
        }
      }
    }
  }

  Future<void> _overrides(AppLocalizations s) async {
    final source = _edited!;
    final index = _templateIndex;
    final port = _activePort;
    bool current() =>
        mounted &&
        identical(source, _edited) &&
        index == _templateIndex &&
        identical(port, _activePort) &&
        !_saving;
    try {
      final decks = source.isCloze
          ? <Int64, String>{}
          : await (port as TemplateDeckPort).templateDecks();
      if (!mounted || !current()) return;
      final t = source.templates[index];
      var deck = t.deck ?? Int64.ZERO;
      var q = t.browserQ ?? '', a = t.browserA ?? '';
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(s.templateOverrides),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!source.isCloze)
                DropdownButtonFormField<Int64>(
                  initialValue: deck,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s.templateTarget),
                  items: [
                    DropdownMenuItem(
                      value: Int64.ZERO,
                      child: Text(s.controlsOriginal),
                    ),
                    if (deck != Int64.ZERO && !decks.containsKey(deck))
                      DropdownMenuItem(
                        value: deck,
                        child: Text(deck.toString()),
                      ),
                    for (final entry in decks.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(
                          entry.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => deck = v ?? Int64.ZERO,
                ),
              Text(s.templateBrowserHelp),
              TextFormField(
                initialValue: q,
                maxLines: 3,
                decoration: InputDecoration(labelText: s.cardTemplateQuestion),
                onChanged: (v) => q = v,
              ),
              TextFormField(
                initialValue: a,
                maxLines: 3,
                decoration: InputDecoration(labelText: s.cardTemplateAnswer),
                onChanged: (v) => a = v,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(s.controlsApply),
            ),
          ],
        ),
      );
      if (ok != true || !current()) return;
      final templates = source.templates.toList();
      templates[index] = t.copyWith(deck: deck, browserQ: q, browserA: a);
      setState(() {
        _edited = source.copyWith(templates: templates);
        _savedMessage = null;
        _error = null;
      });
    } catch (_) {
      if (current()) setState(() => _error = s.deckLoadFailed);
    }
  }

  Future<void> _preview(AppLocalizations strings) async {
    if (_locateIssue(currentOnly: true)) return;
    final draft = _edited!;
    final index = _templateIndex;
    final access = draft.clozeFormat;
    final port = _activePort;
    final generation = _loadGeneration;
    final revision = _fieldInsertViewRevision;
    final route = ModalRoute.of(context);
    bool sameTarget() =>
        mounted &&
        identical(draft, _edited) &&
        index == _templateIndex &&
        revision == _fieldInsertViewRevision &&
        identical(port, _activePort) &&
        identical(port, widget.port) &&
        draft.notetypeId == widget.notetypeId &&
        generation == _loadGeneration &&
        !_targetChangePending &&
        !_saving &&
        identical(route, ModalRoute.of(context)) &&
        route?.isCurrent == true;
    void verifyRoute() {
      if (!sameTarget() || access?.isCurrent == false) {
        throw StateError('The template editor collection changed');
      }
    }

    try {
      final result = access == null
          ? await _activePort.previewNotetypeTemplate(draft, index)
          : await access.previewFormats(draft, index, verifyRoute);
      if (!mounted || _edited != draft || index != _templateIndex) return;
      if (access != null) verifyRoute();
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.cardTemplate),
          content: SizedBox(
            width: 560,
            height: 440,
            child: SingleChildScrollView(
              child: _previewBody(
                strings,
                result,
                '$_activeNotetypeId-$_templateIndex',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
          ],
        ),
      );
    } on SampleTemplateIssue catch (e) {
      if (access != null) {
        if (!sameTarget()) return;
        if (!access.isCurrent) {
          setState(
            () =>
                _error = 'The collection changed. Reopen the template editor.',
          );
          return;
        }
      }
      if (mounted && identical(draft, _edited) && index == _templateIndex) {
        _locateIssue(currentOnly: true, sample: e.number);
      }
    } on Object catch (error) {
      if (access != null && !sameTarget()) return;
      if (mounted) {
        setState(
          () => _error = access?.isCurrent == false
              ? 'The collection changed. Reopen the template editor.'
              : error.toString(),
        );
      }
    }
  }

  VoidCallback? _retryLoadForVisibleTarget() {
    final document = _edited;
    final core = document?.coreSave;
    if (core != null ||
        (document?.sqliteSave != null && document?.clozeFormat == null)) {
      final port = widget.port;
      final id = widget.notetypeId;
      final generation = _loadGeneration;
      final route = ModalRoute.of(context);
      return () {
        if (!mounted ||
            !identical(document, _edited) ||
            !identical(port, widget.port) ||
            id != widget.notetypeId ||
            generation != _loadGeneration ||
            _saving ||
            !identical(route, ModalRoute.of(context)) ||
            route?.isCurrent != true) {
          return;
        }
        _activePort = port;
        _activeNotetypeId = id;
        _targetChangePending = false;
        unawaited(_load());
      };
    }
    final access = document?.clozeFormat;
    if (access == null) return _load;
    if (!access.isCurrent) return null;
    final port = _activePort;
    final id = _activeNotetypeId;
    final generation = _loadGeneration;
    final route = ModalRoute.of(context);
    return () {
      if (!mounted ||
          !identical(document, _edited) ||
          !identical(port, _activePort) ||
          !identical(port, widget.port) ||
          id != _activeNotetypeId ||
          id != widget.notetypeId ||
          generation != _loadGeneration ||
          _targetChangePending ||
          _saving ||
          !identical(route, ModalRoute.of(context)) ||
          route?.isCurrent != true ||
          !access.isCurrent) {
        return;
      }
      unawaited(_load());
    };
  }

  bool _clozeOwnerCurrent(CardTemplateEditorDocument document) =>
      document.clozeFormat?.isCurrent ?? true;

  bool _canInsertField(CardTemplateEditorDocument document) {
    if (_saving ||
        _loading ||
        _saveReadbackFailed ||
        _targetChangePending ||
        !_activePort.canSave ||
        _view == CardTemplateEditorEditTab.STYLING ||
        _templateIndex < 0 ||
        _templateIndex >= document.templates.length ||
        document.fieldNames.isEmpty ||
        !identical(_edited, document) ||
        !identical(widget.port, _activePort) ||
        widget.notetypeId != _activeNotetypeId) {
      return false;
    }
    final owner = document.sortField;
    if (owner != null && !owner.isCurrent) return false;
    if (document.canManageTemplates) return true;
    return document.isCloze &&
        document.canInsertClozeFields &&
        document.clozeFormat?.isCurrent == true &&
        document.templates.length == 1 &&
        document.templates.single.sourceOrdinal == 0 &&
        owner != null &&
        owner.fields.length == document.fieldNames.length &&
        owner.fields.indexed.every(
          (entry) =>
              entry.$2.ordinal == entry.$1 &&
              entry.$2.name == document.fieldNames[entry.$1],
        );
  }

  bool _validInsertText(TextEditingValue value) =>
      (!value.selection.isValid ||
          (value.selection.start >= 0 &&
              value.selection.end <= value.text.length)) &&
      (!value.composing.isValid ||
          (value.composing.isCollapsed &&
              value.composing.end <= value.text.length));

  List<PopupMenuEntry<String>> _fieldInsertItems(
    CardTemplateEditorDocument document,
  ) {
    final text = _text.value;
    _fieldInsertReceipt = null;
    if (!_canInsertField(document) || !_validInsertText(text)) return [];
    final receipt = (
      token: ++_fieldInsertNonce,
      generation: _loadGeneration,
      viewRevision: _fieldInsertViewRevision,
      document: document,
      port: _activePort,
      type: _activeNotetypeId,
      view: _view,
      index: _templateIndex,
      text: text,
      route: ModalRoute.of(context),
      popup: _FieldInsertMenuRoute(),
    );
    _fieldInsertReceipt = receipt;
    return [
      for (final (index, field) in document.fieldNames.indexed)
        PopupMenuItem(
          value: '${receipt.token}:$index',
          child: Builder(
            builder: (context) {
              receipt.popup.record(ModalRoute.of(context), receipt.route);
              return Text(field);
            },
          ),
        ),
    ];
  }

  Future<void> _insertField(String choice) async {
    final receipt = _fieldInsertReceipt;
    _fieldInsertReceipt = null;
    if (receipt == null || !mounted || receipt.popup.inconsistent) return;
    final popup = receipt.popup.route;
    if (popup == null ||
        receipt.route == null ||
        !identical(receipt.popup.navigator, receipt.route!.navigator)) {
      return;
    }
    await popup.completed;
    if (!mounted ||
        receipt.popup.inconsistent ||
        receipt.token != _fieldInsertNonce ||
        !identical(receipt.document, _edited) ||
        receipt.generation != _loadGeneration ||
        receipt.viewRevision != _fieldInsertViewRevision ||
        !identical(receipt.port, _activePort) ||
        !identical(receipt.port, widget.port) ||
        receipt.type != _activeNotetypeId ||
        receipt.type != widget.notetypeId ||
        receipt.view != _view ||
        receipt.index != _templateIndex ||
        receipt.text != _text.value ||
        receipt.route?.isCurrent != true ||
        _targetChangePending ||
        _saving ||
        _loading ||
        !_validInsertText(receipt.text)) {
      return;
    }
    if (receipt.document.clozeFormat?.isCurrent == false ||
        receipt.document.sortField?.isCurrent == false) {
      setState(
        () => _error = 'The collection changed. Reopen the template editor.',
      );
      return;
    }
    if (!_canInsertField(receipt.document)) return;
    final choices = receipt.document.fieldNames;
    final prefix = '${receipt.token}:';
    if (!choice.startsWith(prefix)) return;
    final index = int.tryParse(choice.substring(prefix.length));
    if (index == null ||
        index < 0 ||
        index >= choices.length ||
        choice != '$prefix$index') {
      return;
    }
    final fieldName = choices[index];
    if (fieldName.isEmpty || fieldName.contains(RegExp(r'[{}\r\n]'))) return;
    final value = '{{$fieldName}}';
    // Preserve the original editor's unfocused/invalid-selection append
    // behavior, but only for the exact captured text/selection receipt.
    final selection = receipt.text.selection;
    final start = selection.isValid
        ? selection.start
        : receipt.text.text.length;
    final end = selection.isValid ? selection.end : receipt.text.text.length;
    final updated = receipt.text.text.replaceRange(start, end, value);
    _text.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + value.length),
    );
    _updateText(updated);
  }

  bool _canRenameField(CardTemplateEditorDocument document) =>
      !_saving &&
      !_loading &&
      !_dirty &&
      !_saveReadbackFailed &&
      !_targetChangePending &&
      _activePort.canSave &&
      _original?.fieldRename != null &&
      identical(_original?.fieldRename, document.fieldRename) &&
      identical(_edited?.fieldRename, document.fieldRename) &&
      identical(widget.port, _activePort) &&
      widget.notetypeId == _activeNotetypeId &&
      document.sqliteSave?.isCurrent == true &&
      document.fieldRename?.isCurrent == true;

  bool _matchesRenamedTemplateDocument(
    CardTemplateEditorDocument original,
    CardTemplateEditorDocument refreshed,
    FieldRenameProposal proposal,
  ) {
    if (refreshed.notetypeId != original.notetypeId ||
        refreshed.notetypeName != original.notetypeName ||
        refreshed.styling != original.styling ||
        refreshed.isCloze != original.isCloze ||
        refreshed.sortField?.currentOrdinal != original.sortField?.currentOrdinal ||
        refreshed.templates.length != original.templates.length ||
        proposal.sides.length != original.templates.length * 4) {
      return false;
    }
    String? format(CardTemplateEditorTemplate template, FieldRenameTemplateSide side) =>
        switch (side) {
          FieldRenameTemplateSide.question => template.question,
          FieldRenameTemplateSide.answer => template.answer,
          FieldRenameTemplateSide.browserQuestion => template.browserQ,
          FieldRenameTemplateSide.browserAnswer => template.browserA,
        };
    for (var ordinal = 0; ordinal < original.templates.length; ordinal++) {
      final old = original.templates[ordinal];
      final actual = refreshed.templates[ordinal];
      if (actual.name != old.name ||
          actual.deck != old.deck ||
          actual.sourceOrdinal != old.sourceOrdinal) {
        return false;
      }
      final sides = proposal.sides.sublist(ordinal * 4, ordinal * 4 + 4);
      if (sides.any((side) => side.templateOrdinal != ordinal) ||
          sides.map((side) => side.side).toSet().length != 4) {
        return false;
      }
      for (final side in sides) {
        if (side.templateName != old.name ||
            format(old, side.side) != side.before ||
            format(actual, side.side) != side.after) {
          return false;
        }
      }
    }
    return true;
  }

  bool _sameFieldRenameProposal(
    FieldRenameProposal before,
    FieldRenameProposal after,
  ) {
    if (before.notetypeId != after.notetypeId ||
        before.fieldOrdinal != after.fieldOrdinal ||
        before.fieldId != after.fieldId ||
        before.oldName != after.oldName ||
        before.newName != after.newName ||
        before.sides.length != after.sides.length) {
      return false;
    }
    for (var i = 0; i < before.sides.length; i++) {
      final a = before.sides[i];
      final b = after.sides[i];
      if (a.templateOrdinal != b.templateOrdinal ||
          a.templateId != b.templateId ||
          a.templateName != b.templateName ||
          a.side != b.side ||
          a.before != b.before ||
          a.after != b.after ||
          a.edits.length != b.edits.length) {
        return false;
      }
      for (var j = 0; j < a.edits.length; j++) {
        final x = a.edits[j];
        final y = b.edits[j];
        if (x.start != y.start || x.end != y.end ||
            x.before != y.before || x.after != y.after) {
          return false;
        }
      }
    }
    return true;
  }

  Future<void> _renameField(AppLocalizations strings) async {
    final document = _original;
    final access = document?.fieldRename;
    if (document == null ||
        access == null ||
        access.fields.isEmpty ||
        access.fields.length != document.fieldNames.length ||
        !access.fields.indexed.every((entry) =>
            entry.$2.ordinal == entry.$1 &&
            entry.$2.name == document.fieldNames[entry.$1]) ||
        !_canRenameField(document)) {
      return;
    }
    final edited = _edited;
    final route = ModalRoute.of(context);
    final port = _activePort;
    final id = _activeNotetypeId;
    final generation = _loadGeneration;
    final operation = Object();
    _CoreSortRouteWitness? witness;
    bool sameOperation() =>
        mounted &&
        identical(_fieldRenameOperation, operation) &&
        generation == _loadGeneration &&
        identical(_activePort, port) &&
        identical(widget.port, port) &&
        _activeNotetypeId == id &&
        widget.notetypeId == id &&
        identical(_original, document) &&
        identical(_edited, edited) &&
        !_targetChangePending &&
        !_dirty;
    bool routeCurrent() =>
        sameOperation() &&
        identical(route, ModalRoute.of(context)) &&
        route?.isCurrent == true &&
        (witness?.current ?? true);
    // This callback remains valid through the operation's own intentional
    // field epoch invalidation. The storage checks the old source only before
    // admission, then checks its private operation and expected after-image.
    void verifyRoute() {
      if (!routeCurrent()) {
        throw StateError('The field editor changed; reload before renaming.');
      }
    }
    void verifySource() {
      verifyRoute();
      if (!access.isCurrent || document.sqliteSave?.isCurrent != true) {
        throw StateError('The field editor source changed; reload before renaming.');
      }
    }

    _fieldRenameOperation = operation;
    setState(() {
      _saving = true;
      _error = null;
      _savedMessage = null;
    });
    final fields = List.of(access.fields);
    var selected = fields.first;
    final name = TextEditingController(text: selected.name);
    String? confirmationError;
    var dialogConsumed = false;
    try {
      verifySource();
      final dialog = DialogRoute<FieldRenameProposal>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, update) {
            FieldRenameProposal? proposal;
            String? error = confirmationError;
            if (!access.isCurrent ||
                document.sqliteSave?.isCurrent != true ||
                !sameOperation()) {
              error = 'The field editor changed. Cancel and reload.';
            } else {
              try {
                proposal = access.plan(selected.ordinal, selected.id, name.text);
              } on FieldRenameUnsupported catch (e) {
                error = 'This field rename is not supported: ${e.reason}';
              }
            }
            final confirmed = proposal;
            final affected = confirmed?.sides
                    .where((side) => side.edits.isNotEmpty).toList() ??
                const <FieldRenameSideProposal>[];
            return AlertDialog(
              scrollable: true,
              title: const Text('Rename field'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Rename the selected field and its template references. '
                    'Note values, field positions and existing cards are preserved.',
                  ),
                  DropdownButtonFormField<int>(
                    key: const Key('card-template-rename-field-ordinal'),
                    isExpanded: true,
                    initialValue: selected.ordinal,
                    items: [
                      for (final field in fields)
                        DropdownMenuItem(
                          value: field.ordinal,
                          child: Text('${field.ordinal + 1}. ${field.name}'),
                        ),
                    ],
                    onChanged: (ordinal) {
                      if (ordinal == null) return;
                      update(() {
                        confirmationError = null;
                        selected = fields.singleWhere(
                          (field) => field.ordinal == ordinal,
                        );
                        name.text = selected.name;
                      });
                    },
                  ),
                  TextField(
                    key: const Key('card-template-rename-field-name'),
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Field name'),
                    onChanged: (_) => update(() => confirmationError = null),
                  ),
                  if (error != null)
                    Text(
                      error,
                      key: const Key('card-template-rename-field-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    )
                  else if (confirmed != null) ...[
                    Text(
                      '${confirmed.oldName} → ${confirmed.newName}',
                      key: const Key('card-template-rename-field-confirmation'),
                    ),
                    Text(
                      confirmed.isNoop
                          ? 'No changes'
                          : '${affected.map((side) => side.templateOrdinal).toSet().length} '
                              'templates, ${affected.length} sides affected',
                    ),
                    for (final side in affected)
                      Text('${side.templateName}: ${side.side.name}'),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(strings.cancel),
                ),
                FilledButton(
                  key: const Key('card-template-rename-field-apply'),
                  onPressed: confirmed == null || error != null
                      ? null
                      : () {
                          if (dialogConsumed || !dialogContext.mounted ||
                              ModalRoute.of(dialogContext)?.isCurrent != true) {
                            return;
                          }
                          if (!sameOperation() ||
                              !access.isCurrent ||
                              document.sqliteSave?.isCurrent != true) {
                            update(() {
                              confirmationError =
                                  'The field editor changed. Cancel and reload.';
                            });
                            return;
                          }
                          final FieldRenameProposal current;
                          try {
                            current = access.plan(
                              selected.ordinal, selected.id, name.text,
                            );
                          } on FieldRenameUnsupported catch (e) {
                            update(() {
                              confirmationError =
                                  'This field rename is not supported: ${e.reason}';
                            });
                            return;
                          }
                          if (!_sameFieldRenameProposal(confirmed, current)) {
                            // Rebuild the visible summary; a stale callback
                            // cannot authorize a different field or name.
                            update(() => confirmationError = null);
                            return;
                          }
                          dialogConsumed = true;
                          Navigator.pop(dialogContext, current);
                        },
                  child: Text(strings.rename),
                ),
              ],
            );
          },
        ),
      );
      final proposal = await Navigator.of(context).push(dialog);
      // Only a completed real confirmation route may authorize a write.
      await dialog.completed;
      if (proposal == null || !sameOperation() || proposal.isNoop) return;
      verifySource();
      if (!mounted) return;
      final confirmedRoute = ModalRoute.of(context);
      if (confirmedRoute == null ||
          !identical(confirmedRoute, route) ||
          ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      final routeWitness = _CoreSortRouteWitness(confirmedRoute);
      witness = routeWitness;
      _fieldRenameWitness = routeWitness;
      verifySource();
      final refreshed = await access.apply(proposal, verifyRoute);
      if (!routeCurrent()) {
        if (sameOperation()) {
          setState(() {
            _saveReadbackFailed = true;
            _error = 'Field rename finished while the editor changed. Reload.';
          });
        }
        return;
      }
      final returned = refreshed.fieldRename;
      if (refreshed.notetypeId != id ||
          !_matchesRenamedTemplateDocument(document, refreshed, proposal) ||
          refreshed.sqliteSave?.isCurrent != true ||
          identical(refreshed.sqliteSave, document.sqliteSave) ||
          returned == null ||
          identical(returned, access) ||
          !returned.isCurrent ||
          returned.fields.length != fields.length ||
          refreshed.fieldNames.length != fields.length ||
          !returned.fields.indexed.every((entry) {
            final (index, field) = entry;
            final previous = fields[index];
            final expected = previous.ordinal == proposal.fieldOrdinal
                ? proposal.newName
                : previous.name;
            return field.ordinal == previous.ordinal &&
                field.id == previous.id &&
                field.name == expected &&
                refreshed.fieldNames[index] == expected;
          })) {
        throw const CardTemplateFieldRenameUnconfirmed(
          'The returned field identity did not match the confirmed change.',
        );
      }
      setState(() {
        _original = refreshed;
        _edited = refreshed;
        _syncText(preserveUnchanged: true);
        _savedMessage = 'Field renamed';
      });
    } on Object catch (error) {
      if (!sameOperation()) return;
      final uncertain = error is CardTemplateFieldRenameUnconfirmed;
      if (routeCurrent() || uncertain) {
        setState(() {
          _saveReadbackFailed = uncertain || !access.isCurrent;
          _error = error.toString();
        });
      }
    } finally {
      name.dispose();
      witness?.dispose();
      if (identical(_fieldRenameWitness, witness)) {
        _fieldRenameWitness = null;
      }
      if (mounted && identical(_fieldRenameOperation, operation)) {
        _fieldRenameOperation = null;
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _changeSortField(AppLocalizations strings) async {
    final document = _original;
    final port = _activePort;
    final id = _activeNotetypeId;
    final generation = _loadGeneration;
    final access = document?.sortField;
    if (document == null ||
        access == null ||
        _saving ||
        _dirty ||
        _saveReadbackFailed ||
        _targetChangePending ||
        !access.isCurrent) {
      return;
    }
    if (access is CardTemplateCoreSortFieldPort) {
      await _changeCoreSortField(strings, document, access);
      return;
    }
    bool routeCurrent() =>
        mounted &&
        generation == _loadGeneration &&
        identical(_activePort, port) &&
        identical(widget.port, port) &&
        _activeNotetypeId == id &&
        widget.notetypeId == id &&
        identical(_original, document) &&
        !_targetChangePending &&
        !_dirty;
    void verifyRoute() {
      if (!routeCurrent() || !access.isCurrent) {
        throw StateError('The sort field editor changed; reload first');
      }
    }

    var selected = access.currentOrdinal;
    final ordinal = await showDialog<int>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          scrollable: true,
          title: const Text('Sort field'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Used for Browser sorting. Card templates and note contents are not changed.',
              ),
              DropdownButtonFormField<int>(
                key: const Key('card-template-sort-field-ordinal'),
                isExpanded: true,
                initialValue: selected,
                items: [
                  for (final field in access.fields)
                    DropdownMenuItem(
                      value: field.ordinal,
                      child: Text('${field.ordinal + 1}. ${field.name}'),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) update(() => selected = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(strings.cancel),
            ),
            FilledButton(
              key: const Key('card-template-sort-field-apply'),
              onPressed: () => Navigator.pop(dialog, selected),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    if (ordinal == null || !routeCurrent()) return;
    setState(() {
      _saving = true;
      _error = null;
      _savedMessage = null;
    });
    try {
      verifyRoute();
      final refreshed = await access.changeSortField(ordinal, verifyRoute);
      if (!routeCurrent()) return;
      final refreshedAccess = refreshed.sortField;
      if (refreshed.notetypeId != id ||
          refreshedAccess == null ||
          !refreshedAccess.isCurrent ||
          refreshedAccess.currentOrdinal != ordinal) {
        throw StateError('Saved sort field could not be confirmed');
      }
      setState(() {
        _original = refreshed;
        _edited = refreshed;
        _syncText(preserveUnchanged: true);
        _saving = false;
        if (ordinal != access.currentOrdinal) {
          _savedMessage = 'Sort field saved';
        }
      });
    } on Object catch (error) {
      if (!routeCurrent()) return;
      setState(() {
        _saving = false;
        // The operation may have committed before a failed flush/readback.
        // Never replay an old snapshot; allow an explicit fresh reload.
        _saveReadbackFailed = true;
        _error =
            'Sort field update could not be confirmed. Reload before retrying.\n$error';
      });
    }
  }

  Future<void> _changeCoreSortField(
    AppLocalizations strings,
    CardTemplateEditorDocument document,
    CardTemplateCoreSortFieldPort access,
  ) async {
    final edited = _edited;
    final port = _activePort;
    final id = _activeNotetypeId;
    final generation = _loadGeneration;
    final route = ModalRoute.of(context);
    final operation = Object();
    _CoreSortRouteWitness? witness;
    bool sameOperation() =>
        mounted &&
        identical(_coreSortOperation, operation) &&
        generation == _loadGeneration &&
        identical(_activePort, port) &&
        identical(_original, document) &&
        identical(_edited, edited);
    bool routeCurrent() =>
        sameOperation() &&
        identical(widget.port, port) &&
        _activeNotetypeId == id &&
        widget.notetypeId == id &&
        !_targetChangePending &&
        !_dirty &&
        identical(route, ModalRoute.of(context)) &&
        route?.isCurrent == true &&
        (witness?.current ?? true);
    void verifyRoute() {
      if (!routeCurrent() || !access.isCurrent ||
          (_coreSortCancelled && !_coreSortDispatching)) {
        throw const CardTemplateCoreSortRejected(
          'The sort field check was cancelled or the editor changed.',
        );
      }
    }

    _coreSortOperation = operation;
    setState(() {
      _saving = true;
      _coreSortCancelled = false;
      _coreSortDispatching = false;
      _coreSortProgress = null;
      _error = null;
      _savedMessage = null;
    });
    try {
      verifyRoute();
      var selected = access.currentOrdinal;
      final dialog = DialogRoute<int>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
            scrollable: true,
            title: const Text('Sort field'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'All notes of this type will have their Browser sort values '
                  'recalculated. This may require a full sync. Note contents '
                  'will not be changed. No sync will be started here.',
                ),
                DropdownButtonFormField<int>(
                  key: const Key('card-template-sort-field-ordinal'),
                  isExpanded: true,
                  initialValue: selected,
                  items: [
                    for (final field in access.fields)
                      DropdownMenuItem(
                        value: field.ordinal,
                        child: Text('${field.ordinal + 1}. ${field.name}'),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) update(() => selected = value);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(strings.cancel),
              ),
              FilledButton(
                key: const Key('card-template-sort-field-apply'),
                onPressed: () => Navigator.pop(dialogContext, selected),
                child: const Text('Apply'),
              ),
            ],
          ),
        ),
      );
      final ordinal = await Navigator.of(context).push(dialog);
      // Wait until the actual confirmation route has finished its exit.
      await dialog.completed;
      if (ordinal == null || !sameOperation()) {
        return;
      }
      verifyRoute();
      if (!mounted) {
        return;
      }
      final confirmedRoute=ModalRoute.of(context);
      if(confirmedRoute==null||!identical(confirmedRoute,route)||
          ModalRoute.isCurrentOf(context)!=true){
        return;
      }
      // Only now: the confirmation route's completed exit was not itself
      // an invalidation. Every subsequent cover is permanent for this op.
      final routeWitness=_CoreSortRouteWitness(confirmedRoute);
      witness=routeWitness;
      _coreSortWitness=routeWitness;
      verifyRoute();
      setState(() {
        _coreSortProgress = (stage: 'Checking collection', done: 0, total: 0);
      });
      final refreshed = await access.changeSortFieldWithProgress(
        ordinal,
        verifyRoute,
        (stage, done, total) {
          verifyRoute();
          if (_coreSortProgress?.stage != stage || done == total || done % 32 == 0) {
            setState(() {
              _coreSortProgress = (stage: stage, done: done, total: total);
            });
          }
        },
        () {
          verifyRoute();
          setState(() {
            _coreSortDispatching = true;
            _coreSortProgress = (stage: 'Applying sort field', done: 0, total: 0);
          });
        },
      );
      // The previous receipt has been consumed after a confirmed mutation.
      if (!routeCurrent()) {
        if (sameOperation()) {
          setState(() {
            _saveReadbackFailed = true;
            _error = const CardTemplateCoreSortUnconfirmed().toString();
          });
        }
        return;
      }
      final returned = refreshed.sortField;
      if (refreshed.notetypeId != id ||
          returned is! CardTemplateCoreSortFieldPort ||
          !returned.isCurrent ||
          returned.currentOrdinal != ordinal ||
          refreshed.coreSave?.isCurrent != true) {
        throw const CardTemplateCoreSortUnconfirmed();
      }
      setState(() {
        _original = refreshed;
        _edited = refreshed;
        _syncText(preserveUnchanged: true);
        if (ordinal != access.currentOrdinal) {
          _savedMessage = 'Sort field saved';
        }
      });
    } on Object catch (error) {
      if (!sameOperation()) {
        return;
      }
      final uncertain = error is CardTemplateCoreSortUnconfirmed;
      if (routeCurrent()) {
        setState(() {
          _saveReadbackFailed = uncertain || !access.isCurrent;
          if (_coreSortCancelled && !uncertain) {
            _error = null;
          } else {
            _error = error.toString();
          }
        });
      } else if (uncertain) {
        // The same editor may become visible again. It needs a reload, but
        // never receive a success or replace a newly requested target.
        setState(() {
          _saveReadbackFailed = true;
          _error = const CardTemplateCoreSortUnconfirmed().toString();
        });
      }
    } finally {
      witness?.dispose();
      if(identical(_coreSortWitness,witness)){
        _coreSortWitness=null;
      }
      if (mounted && identical(_coreSortOperation, operation)) {
        _coreSortOperation = null;
        setState(() {
          _saving = false;
          _coreSortCancelled = false;
          _coreSortDispatching = false;
          _coreSortProgress = null;
        });
      }
    }
  }

  Future<void> _restoreSqliteStock(
    AppLocalizations strings,
    CardTemplateSqliteSavePort access,
  ) async {
    final original = _original!;
    final edited = _edited!;
    final port = _activePort;
    final id = _activeNotetypeId;
    final generation = _loadGeneration;
    final route = ModalRoute.of(context);
    final operation = Object();
    _CoreSortRouteWitness? witness;
    bool sameOperation() =>
        mounted &&
        identical(_sqliteSaveOperation, operation) &&
        generation == _loadGeneration &&
        identical(port, _activePort) &&
        _activeNotetypeId == id &&
        identical(original, _original) &&
        identical(edited, _edited);
    bool sameVisibleTarget() =>
        sameOperation() &&
        identical(port, widget.port) &&
        widget.notetypeId == id &&
        !_targetChangePending &&
        identical(route, ModalRoute.of(context)) &&
        route?.isCurrent == true;
    bool routeCurrent() =>
        sameVisibleTarget() && (witness?.current ?? true);
    void verifyRoute() {
      if (!routeCurrent() || !_saving || !access.isCurrent) {
        throw StateError('The template editor collection changed.');
      }
    }

    _sqliteSaveOperation = operation;
    setState(() {
      _saving = true;
      _error = null;
      _savedMessage = null;
    });
    try {
      verifyRoute();
      if (_dirty) {
        final dialog = DialogRoute<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(strings.cardTemplateDiscardTitle),
            content: Text(strings.cardTemplateRestoreStockConfirm),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(
                  MaterialLocalizations.of(dialogContext).cancelButtonLabel,
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(strings.discardChanges),
              ),
            ],
          ),
        );
        final confirmed = await Navigator.of(context).push(dialog);
        await dialog.completed;
        if (confirmed != true || !sameOperation()) return;
      }
      if (!mounted) return;
      verifyRoute();
      final confirmedRoute = ModalRoute.of(context);
      if (confirmedRoute == null ||
          !identical(confirmedRoute, route) ||
          ModalRoute.isCurrentOf(context) != true) {
        throw StateError('The template editor route changed.');
      }
      final routeWitness = _CoreSortRouteWitness(confirmedRoute);
      witness = routeWitness;
      _sqliteSaveWitness = routeWitness;
      verifyRoute();
      widget.onRestoreAttempted?.call(id);
      verifyRoute();
      final refreshed = await access.restoreStock(verifyRoute);
      if (!routeCurrent() ||
          refreshed.notetypeId != id ||
          refreshed.sqliteSave?.isCurrent != true) {
        throw const CardTemplateSqliteSaveUnconfirmed('Stock restore readback changed.');
      }
      setState(() {
        _original = refreshed;
        _edited = refreshed;
        _templateIndex = 0;
        _view = CardTemplateEditorEditTab.FRONT;
        _syncText();
        _saving = false;
      });
    } on Object catch (error) {
      if (!sameOperation()) return;
      final uncertain = error is CardTemplateSqliteSaveUnconfirmed;
      if (identical(port, widget.port) && widget.notetypeId == id) {
        setState(() {
          _saveReadbackFailed = uncertain;
          _error = error.toString();
        });
      } else if (uncertain) {
        setState(() => _saveReadbackFailed = true);
      }
    } finally {
      witness?.dispose();
      if (identical(_sqliteSaveWitness, witness)) {
        _sqliteSaveWitness = null;
      }
      if (mounted && identical(_sqliteSaveOperation, operation)) {
        _sqliteSaveOperation = null;
        if (_saving) setState(() => _saving = false);
        if (_targetChangePending && _saveReadbackFailed &&
            (!identical(port, widget.port) || widget.notetypeId != id)) {
          _activePort = widget.port;
          _activeNotetypeId = widget.notetypeId;
          _targetChangePending = false;
          await _load();
        }
      }
    }
  }

  Future<void> _restoreStock(AppLocalizations strings) async {
    if (_saving) return;
    final sqlite = _edited?.sqliteSave;
    if (sqlite != null) {
      await _restoreSqliteStock(strings, sqlite);
      return;
    }
    if (_dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.cardTemplateDiscardTitle),
          content: Text(strings.cardTemplateRestoreStockConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.discardChanges),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _savedMessage = null;
    });
    try {
      widget.onRestoreAttempted?.call(_activeNotetypeId);
      await _activePort.restoreNotetypeToStock(_activeNotetypeId);
      if (!mounted) return;
      await _load();
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<void> _requestClose() async {
    if (_saving) return;
    if (_dirty && !_saveReadbackFailed) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.cardTemplateDiscardTitle),
          content: Text(AppLocalizations.of(context)!.cardTemplateDiscardBody),
          actions: [
            TextButton(
              key: const Key('card-template-discard-cancel'),
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              key: const Key('card-template-discard-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(AppLocalizations.of(context)!.discardChanges),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    final onClose = widget.onClose;
    if (onClose != null) {
      onClose();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return PopScope(
      canPop: (!_dirty || _saveReadbackFailed) && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('card-template-editor-back'),
            onPressed: _requestClose,
            icon: Icon(Icons.arrow_back, semanticLabel: strings.back),
            tooltip: strings.back,
          ),
          title: Text(_edited?.notetypeName ?? strings.cardTemplateEditorTitle),
          actions: [
            TextButton(
              key: const Key('card-template-save'),
              onPressed:
                  _dirty &&
                      !_saving &&
                      !_saveReadbackFailed &&
                      _activePort.canSave &&
                      _clozeOwnerCurrent(_edited!)
                  ? _save
                  : null,
              child: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(strings.save),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null && (_edited == null || _saveReadbackFailed)
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, key: const Key('card-template-save-error')),
                    TextButton(
                      key: const Key('card-template-editor-reload'),
                      onPressed: _retryLoadForVisibleTarget(),
                      child: Text(strings.tryAgain),
                    ),
                  ],
                ),
              )
            : _buildEditor(strings),
      ),
    );
  }

  Widget _buildEditor(AppLocalizations strings) {
    final document = _edited!;
    final saveUnavailableMessage = !_activePort.canSave
        ? _activePort.saveUnavailableMessage
        : _activePort.saveUnavailableMessage == null
        ? null
        : strings.cardTemplateSaveUnavailable;
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: constraints.maxWidth < 600 ? 16 : 32,
              vertical: 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (saveUnavailableMessage != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline),
                          const SizedBox(width: 12),
                          Expanded(child: Text(saveUnavailableMessage)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_targetChangePending) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(strings.cardTemplateTargetChangedMessage),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_coreSortProgress case final progress?) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            progress.total > 0
                                ? '${progress.stage}: ${progress.done}/${progress.total}'
                                : progress.stage,
                            key: const Key('card-template-core-sort-progress'),
                          ),
                          LinearProgressIndicator(
                            value: progress.total > 0
                                ? progress.done / progress.total
                                : null,
                          ),
                          if (!_coreSortDispatching)
                            TextButton(
                              key: const Key('card-template-core-sort-cancel'),
                              onPressed: _coreSortCancelled
                                  ? null
                                  : () => setState(() => _coreSortCancelled = true),
                              child: Text(strings.cancel),
                            )
                          else
                            const Text('Applying and checking the result; cannot cancel.'),
                        ],
                      ),
                    ),
                  ),
                ],
                if (document.canRestoreStock)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('card-template-restore-stock'),
                      onPressed: _saving ? null : () => _restoreStock(strings),
                      icon: const Icon(Icons.restore),
                      label: Text(strings.cardTemplateRestoreStock),
                    ),
                  ),
                if (document.sortField case final sortField?) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('card-template-sort-field'),
                      onPressed:
                          _saving ||
                              _dirty ||
                              _saveReadbackFailed ||
                              _targetChangePending ||
                              !sortField.isCurrent
                          ? null
                          : () => _changeSortField(strings),
                      icon: const Icon(Icons.sort),
                      label: Text(
                        'Sort field: ${sortField.fields.firstWhere((field) => field.ordinal == sortField.currentOrdinal).name}',
                      ),
                    ),
                  ),
                ],
                if (document.fieldRename != null) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('card-template-rename-field'),
                      onPressed: _canRenameField(document)
                          ? () => _renameField(strings)
                          : null,
                      icon: const Icon(Icons.drive_file_rename_outline),
                      label: const Text('Rename field'),
                    ),
                  ),
                  if (document.fieldRename?.isCurrent != true)
                    const Text(
                      'The field structure changed. Reload the editor before renaming.',
                      key: Key('card-template-rename-field-stale'),
                    ),
                ],
                if (document.templates.isNotEmpty) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<int>(
                        isExpanded: true,
                        key: const Key('card-template-select-template'),
                        initialValue: _templateIndex,
                        decoration: InputDecoration(
                          labelText: strings.cardTemplate,
                        ),
                        items: [
                          for (var i = 0; i < document.templates.length; i++)
                            DropdownMenuItem(
                              value: i,
                              child: Text(
                                document.templates[i].name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (index) {
                                if (index != null) _selectTemplate(index);
                              },
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Wrap(
                          spacing: 0,
                          children: [
                            IconButton(
                              key: const Key('card-template-add'),
                              tooltip: strings.add,
                              onPressed: _saving || !document.canManageTemplates
                                  ? null
                                  : () => _addTemplate(strings),
                              icon: const Icon(Icons.add),
                            ),
                            IconButton(
                              key: const Key('card-template-rename'),
                              tooltip: strings.rename,
                              onPressed: _saving || !document.canManageTemplates
                                  ? null
                                  : () => _renameTemplate(strings),
                              icon: const Icon(Icons.drive_file_rename_outline),
                            ),
                            IconButton(
                              key: const Key('card-template-remove'),
                              tooltip: strings.deleteDeck,
                              onPressed:
                                  _saving ||
                                      !document.canManageTemplates ||
                                      document.templates.length < 2
                                  ? null
                                  : _removeTemplate,
                              icon: const Icon(Icons.delete_outline),
                            ),
                            IconButton(
                              key: const Key('card-template-move-up'),
                              tooltip: strings.cardTemplateMoveUp,
                              onPressed:
                                  _saving ||
                                      !document.canManageTemplates ||
                                      _templateIndex == 0
                                  ? null
                                  : () => _moveTemplate(-1),
                              icon: const Icon(Icons.arrow_upward),
                            ),
                            IconButton(
                              key: const Key('card-template-move-down'),
                              tooltip: strings.cardTemplateMoveDown,
                              onPressed:
                                  _saving ||
                                      !document.canManageTemplates ||
                                      _templateIndex ==
                                          document.templates.length - 1
                                  ? null
                                  : () => _moveTemplate(1),
                              icon: const Icon(Icons.arrow_downward),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                SegmentedButton<CardTemplateEditorEditTab>(
                  segments: [
                    ButtonSegment(
                      value: CardTemplateEditorEditTab.FRONT,
                      label: Text(
                        strings.cardTemplateFrontTab,
                        key: const Key('card-template-tab-front'),
                      ),
                      icon: const Icon(Icons.help_outline),
                    ),
                    ButtonSegment(
                      value: CardTemplateEditorEditTab.BACK,
                      label: Text(
                        strings.cardTemplateBackTab,
                        key: const Key('card-template-tab-back'),
                      ),
                      icon: const Icon(Icons.flip_to_back),
                    ),
                    ButtonSegment(
                      value: CardTemplateEditorEditTab.STYLING,
                      label: Text(
                        strings.cardTemplateStylingTab,
                        key: const Key('card-template-tab-styling'),
                      ),
                      icon: const Icon(Icons.brush_outlined),
                    ),
                  ],
                  selected: {_view},
                  onSelectionChanged: _saving
                      ? null
                      : (selection) => _selectView(selection.single),
                ),
                if (document.templates.isNotEmpty &&
                    _view != CardTemplateEditorEditTab.STYLING &&
                    document.fieldNames.isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: PopupMenuButton<String>(
                      key: const Key('card-template-insert-field'),
                      tooltip: strings.cardTemplateInsertField,
                      enabled: _canInsertField(document),
                      onSelected: _insertField,
                      onCanceled: () => _fieldInsertReceipt = null,
                      itemBuilder: (context) => _fieldInsertItems(document),
                      child: TextButton.icon(
                        onPressed: null,
                        icon: Icon(Icons.input),
                        label: Text(strings.cardTemplateInsertField),
                      ),
                    ),
                  ),
                if (document.templates.isNotEmpty &&
                    _activePort.canSave &&
                    _activePort is TemplateDeckPort)
                  TextButton.icon(
                    onPressed: _saving ? null : () => _overrides(strings),
                    icon: const Icon(Icons.tune),
                    label: Text(strings.templateOverrides),
                  ),
                if (document.templates.isNotEmpty && _activePort.canSave)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('card-template-preview'),
                      onPressed: _saving || !_clozeOwnerCurrent(document)
                          ? null
                          : () => _preview(strings),
                      icon: const Icon(Icons.visibility_outlined),
                      label: Text(strings.cardTemplate),
                    ),
                  ),
                const SizedBox(height: 16),
                KeyedSubtree(
                  key: _fieldAnchor,
                  child: TextField(
                    key: const Key('card-template-editor-text'),
                    controller: _text,
                    focusNode: _focus,
                    enabled:
                        !_saving &&
                        (_view == CardTemplateEditorEditTab.STYLING ||
                            document.templates.isNotEmpty),
                    minLines: 12,
                    maxLines: 24,
                    autocorrect: false,
                    enableSuggestions: false,
                    textCapitalization: TextCapitalization.none,
                    decoration: InputDecoration(
                      labelText: switch (_view) {
                        CardTemplateEditorEditTab.FRONT =>
                          strings.cardTemplateQuestion,
                        CardTemplateEditorEditTab.BACK =>
                          strings.cardTemplateAnswer,
                        CardTemplateEditorEditTab.STYLING =>
                          strings.cardTemplateCss,
                      },
                      alignLabelWithHint: true,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged:
                        document.templates.isNotEmpty ||
                            _view == CardTemplateEditorEditTab.STYLING
                        ? _updateText
                        : null,
                  ),
                ),
                if (document.templates.isNotEmpty && _activePort.canSave) ...[
                  SwitchListTile(
                    key: const Key('live-preview'),
                    title: Text(strings.templateLive),
                    value: _live,
                    onChanged: (value) => setState(() => _live = value),
                  ),
                  if (_live)
                    _LiveTemplate(
                      locate: (sample) =>
                          _locateIssue(sample: sample, currentOnly: true),
                      port: _activePort,
                      document: document,
                      index: _templateIndex,
                    ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    key: const Key('card-template-save-error'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                if (_savedMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _savedMessage!,
                    key: const Key('card-template-saved-message'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _previewBody(
  AppLocalizations strings,
  CardTemplateEditorPreview preview,
  String token,
) {
  Widget side(String side, String html) {
    final id = '$token-$side';
    return SizedBox(
      height: 180,
      child: PreviewerScriptView(
        key: Key('card-template-preview-$side'),
        document: buildPreviewerScriptDocument(
          cardHtml: '<style>${preview.styling}</style>$html',
          cardNumber: preview.cardNumber,
          documentToken: id,
        ),
        documentToken: id,
        onCommand: (_) {},
      ),
    );
  }

  bool unsupported(String source) {
    final fragment = parser.parseFragment(source);
    fragment.querySelectorAll('script,style').forEach((node) => node.remove());
    if (fragment.querySelector('tts,[data-anki-tts-unavailable]') != null ||
        RegExp(
          r'\[sound:[^\]]+\]|\[anki:tts\b',
          caseSensitive: false,
        ).hasMatch(fragment.text ?? '')) {
      return true;
    }
    for (final element in fragment.querySelectorAll('audio,video,img')) {
      final refs = [
        element.attributes['src'],
        for (final child in element.querySelectorAll('source'))
          child.attributes['src'],
      ].whereType<String>().where((v) => v.isNotEmpty);
      if (refs.isNotEmpty &&
          refs.every(
            (v) =>
                !const {
                  'https',
                  'http',
                  'data',
                  'blob',
                }.contains(Uri.tryParse(v.trim())?.scheme) &&
                !(kIsWeb && v.trim().startsWith('//')),
          )) {
        return true;
      }
    }
    return false;
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (unsupported(preview.question) || unsupported(preview.answer))
        Text(strings.previewMediaUnavailable),
      Text(strings.cardTemplateQuestion),
      side('question', preview.question),
      const SizedBox(height: 16),
      Text(strings.cardTemplateAnswer),
      side('answer', preview.answer),
    ],
  );
}

class _LiveTemplate extends StatefulWidget {
  final ValueChanged<int?> locate;
  const _LiveTemplate({
    required this.locate,
    required this.port,
    required this.document,
    required this.index,
  });
  final CardTemplateEditorPort port;
  final CardTemplateEditorDocument document;
  final int index;
  @override
  State<_LiveTemplate> createState() => _LiveTemplateState();
}

class _LiveTemplateState extends State<_LiveTemplate> {
  Timer? timer;
  int revision = 0;
  CardTemplateEditorPreview? result;
  int? sample;
  bool syntax = false;
  bool failed = false;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void didUpdateWidget(_LiveTemplate old) {
    super.didUpdateWidget(old);
    if (old.document != widget.document ||
        old.index != widget.index ||
        old.port != widget.port) {
      refresh();
    }
  }

  void refresh() {
    timer?.cancel();
    final version = ++revision;
    sample = null;
    syntax = false;
    failed = false;
    result = null;
    timer = Timer(const Duration(milliseconds: 350), () async {
      final template = widget.document.templates[widget.index];
      if ([template.question, template.answer].any(
        (s) =>
            templateIssue(
              s,
              widget.document.fieldNames,
              widget.document.isCloze ? null : widget.index + 1,
            ) !=
            null,
      )) {
        setState(() => syntax = true);
        return;
      }
      try {
        final value = await widget.port.previewNotetypeTemplate(
          widget.document,
          widget.index,
        );
        if (mounted && revision == version) setState(() => result = value);
      } on SampleTemplateIssue catch (e) {
        if (mounted && revision == version) {
          setState(() {
            syntax = true;
            sample = e.number;
          });
        }
      } on Object {
        if (mounted && revision == version) setState(() => failed = true);
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    if (syntax) {
      return TextButton(
        onPressed: () => widget.locate(sample),
        child: Text(strings.templateLocate),
      );
    }
    if (failed) return Text(strings.templateRenderFailed);
    if (result == null) return const LinearProgressIndicator();
    return _previewBody(
      strings,
      result!,
      'live-${widget.document.notetypeId}-${widget.index}-$revision',
    );
  }
}

class SampleTemplateIssue implements Exception {
  final int number;
  const SampleTemplateIssue(this.number);
}
