/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_dart/anki_dart.dart' show CardTemplateEditorEditTab;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';

/// A user-editable projection of one collection note type's card templates.
final class CardTemplateEditorTemplate {
  const CardTemplateEditorTemplate({
    required this.name,
    required this.question,
    required this.answer,
  });

  final String name;
  final String question;
  final String answer;

  CardTemplateEditorTemplate copyWith({String? question, String? answer}) =>
      CardTemplateEditorTemplate(
        name: name,
        question: question ?? this.question,
        answer: answer ?? this.answer,
      );

  @override
  bool operator ==(Object other) =>
      other is CardTemplateEditorTemplate &&
      other.name == name &&
      other.question == question &&
      other.answer == answer;

  @override
  int get hashCode => Object.hash(name, question, answer);
}

/// The source template values displayed and edited by the Flutter surface.
final class CardTemplateEditorDocument {
  CardTemplateEditorDocument({
    required this.notetypeId,
    required this.notetypeName,
    required this.styling,
    required List<CardTemplateEditorTemplate> templates,
  }) : templates = List.unmodifiable(templates);

  final Int64 notetypeId;
  final String notetypeName;
  final String styling;
  final List<CardTemplateEditorTemplate> templates;

  CardTemplateEditorDocument copyWith({
    String? styling,
    List<CardTemplateEditorTemplate>? templates,
  }) => CardTemplateEditorDocument(
    notetypeId: notetypeId,
    notetypeName: notetypeName,
    styling: styling ?? this.styling,
    templates: templates ?? this.templates,
  );

  bool hasSameValues(CardTemplateEditorDocument other) =>
      notetypeId == other.notetypeId &&
      notetypeName == other.notetypeName &&
      styling == other.styling &&
      templates.length == other.templates.length &&
      List.generate(
        templates.length,
        (index) => templates[index] == other.templates[index],
      ).every((same) => same);
}

/// Collection routing boundary for reading and saving a card template draft.
abstract interface class CardTemplateEditorPort {
  bool get canSave;
  String? get saveUnavailableMessage;

  Future<CardTemplateEditorDocument> loadNotetypeTemplates(Int64 notetypeId);

  /// Completes only after collection persistence and undo tracking complete.
  Future<void> saveNotetypeTemplates(CardTemplateEditorDocument edited);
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
    super.key,
  });

  final CardTemplateEditorPort port;
  final Int64 notetypeId;
  final VoidCallback? onClose;

  @override
  State<CardTemplateEditorScreen> createState() =>
      _CardTemplateEditorScreenState();
}

final class _CardTemplateEditorScreenState
    extends State<CardTemplateEditorScreen> {
  CardTemplateEditorDocument? _original;
  CardTemplateEditorDocument? _edited;
  CardTemplateEditorEditTab _view = CardTemplateEditorEditTab.FRONT;
  int _templateIndex = 0;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _savedMessage;
  late CardTemplateEditorPort _activePort;
  late Int64 _activeNotetypeId;
  int _loadGeneration = 0;
  bool _targetChangePending = false;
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
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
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
      setState(() => _loading = false);
    } on Object catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  void _syncText() {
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
    _text.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  void _selectView(CardTemplateEditorEditTab view) {
    if (_view == view) return;
    setState(() {
      _view = view;
      _error = null;
      _savedMessage = null;
      _syncText();
    });
  }

  void _selectTemplate(int index) {
    if (index == _templateIndex) return;
    setState(() {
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

  Future<void> _save() async {
    if (_saving || !_dirty) return;
    setState(() {
      _saving = true;
      _error = null;
      _savedMessage = null;
    });
    try {
      final edited = _edited!;
      await _activePort.saveNotetypeTemplates(edited);
      if (!mounted) return;
      setState(() {
        _original = edited;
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
        _error = error.toString();
      });
    }
  }

  Future<void> _requestClose() async {
    if (_saving) return;
    if (_dirty) {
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
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('card-template-editor-back'),
            onPressed: _requestClose,
            icon: const Icon(Icons.arrow_back),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          ),
          title: Text(_edited?.notetypeName ?? strings.cardTemplateEditorTitle),
          actions: [
            TextButton(
              key: const Key('card-template-save'),
              onPressed: _dirty && !_saving && _activePort.canSave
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
            : _error != null && _edited == null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!),
                    TextButton(onPressed: _load, child: Text(strings.tryAgain)),
                  ],
                ),
              )
            : _buildEditor(strings),
      ),
    );
  }

  Widget _buildEditor(AppLocalizations strings) {
    final document = _edited!;
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: constraints.maxWidth < 600 ? 16 : 32,
              vertical: 20,
            ),
            children: [
              if (!_activePort.canSave &&
                  _activePort.saveUnavailableMessage != null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(_activePort.saveUnavailableMessage!),
                        ),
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
              if (document.templates.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  key: const Key('card-template-select-template'),
                  initialValue: _templateIndex,
                  decoration: InputDecoration(labelText: strings.cardTemplate),
                  items: [
                    for (var i = 0; i < document.templates.length; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(document.templates[i].name),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (index) {
                          if (index != null) _selectTemplate(index);
                        },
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
              const SizedBox(height: 16),
              TextField(
                key: const Key('card-template-editor-text'),
                controller: _text,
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
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  key: const Key('card-template-save-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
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
    );
  }
}
