/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';
import 'study_preferences.dart';
import 'audio_button_preferences.dart';
import 'display_import.dart';
import 'core_collection_flows.dart';
import 'backup_history_screen.dart';
import 'reviewer_input_preferences.dart';
import 'reviewer_display_preferences.dart';
import 'reviewer_controls.dart';

/// Shared application preferences whose consumers are implemented in Flutter.
///
/// Source-compatible keys are kept in the app-wide SharedPreferences store,
/// matching AnkiDroid's preference scope across profile switches.
final class GlobalPreferencesScreen extends StatefulWidget {
  const GlobalPreferencesScreen({
    this.preferences,
    this.displayPicker = pickDisplayPreferences,
    this.onClose,
    this.onThemeModeChanged,
    this.onLocaleChanged,
    this.backupFlows,
    this.studyPreferences,
    this.onBackupRestoreCompleted,
    super.key,
  });

  final SharedPreferencesAsync? preferences;
  final Future<DisplayImport?> Function() displayPicker;
  final VoidCallback? onClose;
  final ValueChanged<ThemeMode>? onThemeModeChanged;
  final ValueChanged<Locale?>? onLocaleChanged;
  final StudyPreferences? studyPreferences;
  final BackupHistoryActions? backupFlows;
  final Future<void> Function()? onBackupRestoreCompleted;

  @override
  State<GlobalPreferencesScreen> createState() =>
      _GlobalPreferencesScreenState();
}

// Translation of these newly introduced result/status phrases is deferred.
// Existing localized preview decisions, setting names, cancel/confirm and
// complete-import strings continue to use AppLocalizations.
final class _DisplayPreviewRoute extends DialogRoute<bool> {
  _DisplayPreviewRoute({
    required super.context,
    required super.builder,
    super.themes,
    super.barrierColor,
  });

  bool everCovered = false;

  @override
  void didChangeNext(Route<dynamic>? nextRoute) {
    // PageRoute can suppress a PopupRoute secondary animation; the actual
    // navigator adjacency change still witnesses even a zero-duration ABA.
    if (nextRoute != null) everCovered = true;
    super.didChangeNext(nextRoute);
  }

  @override
  void didPopNext(Route<dynamic> nextRoute) {
    everCovered = true;
    super.didPopNext(nextRoute);
  }
}

abstract final class _DisplayImportText {
  static const currentUnavailable = 'Current value unavailable';
  static const legacyHiddenRange =
      'Legacy-compatible value; current native range: 100–200. Not admitted.';
  static const noFurtherWrites = 'No further writes attempted.';
  static const reviewCurrent = 'Review current settings (read only)';
  static const unconfirmed =
      'Unconfirmed; review current settings. Do not replay.';

  static String current(Object? value) =>
      value == null ? currentUnavailable : 'Current: $value';

  static String proposed(Object? value) => 'Proposed: $value';

  static String label(DisplayImportState state) => switch (state) {
    DisplayImportState.confirmed => 'Confirmed',
    DisplayImportState.kept => 'Kept current setting',
    DisplayImportState.observedUnchanged => 'Observed unchanged',
    DisplayImportState.unconfirmed => 'Unconfirmed',
    DisplayImportState.notAttempted => 'Not attempted',
  };

  static String slug(DisplayImportState state) => switch (state) {
    DisplayImportState.confirmed => 'confirmed',
    DisplayImportState.kept => 'kept',
    DisplayImportState.observedUnchanged => 'observed-unchanged',
    DisplayImportState.unconfirmed => 'unconfirmed',
    DisplayImportState.notAttempted => 'not-attempted',
  };
}

final class _GlobalPreferencesScreenState
    extends State<GlobalPreferencesScreen> {
  String? _query;

  static const _themeKey = 'appTheme';
  static const _languageKey = 'language';
  static const _browserFontSizeKey = 'relativeCardBrowserFontSize';
  static const _showBrowserMediaFilenamesKey =
      'card_browser_show_media_filenames';

  SharedPreferencesAsync get _store =>
      widget.preferences ?? SharedPreferencesAsync();

  Future<void>? _loading;
  String? _loadError;
  String? _saveError;
  ThemeMode _themeMode = ThemeMode.system;
  String _language = '';
  bool _awake = false;
  final _sizes = <String, double>{};
  bool _gestureCornerTouch = false;
  bool _gesturesEnabled = false;
  bool _audioAvailable = true;
  bool _showAudioPlayButtons = true;
  bool _showAnswerButtons = true;
  bool _hideHardAndEasy = false;
  bool _centerVertically = false;
  String _answerButtonPosition = 'bottom';
  bool _showTopbar = true;
  double _swipeSensitivity = ReviewerInputPreferences.defaultSwipeSensitivity
      .toDouble();
  double _doubleTapTimeout = ReviewerInputPreferences.defaultDoubleTapTimeout
      .toDouble();
  double _browserFontSize = 100;
  bool _showBrowserMediaFilenames = false;

  @override
  void initState() {
    super.initState();
    _loading = _load();
  }

  bool _importing = false;
  int _saving = 0;
  int _importGeneration = 0;
  int? _activeImport;
  int _loadGeneration = 0;
  VoidCallback? _hostCoverageCheck;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hostCoverageCheck?.call();
  }

  @override
  void didUpdateWidget(covariant GlobalPreferencesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.preferences, widget.preferences)) {
      _importGeneration++;
      _activeImport = null;
      _hostCoverageCheck = null;
      _importing = false;
      final generation = _importGeneration;
      final configured = widget.preferences;
      _loading = _load(
        importStore: _store,
        importCurrent: () =>
            mounted &&
            generation == _importGeneration &&
            identical(widget.preferences, configured),
      );
    }
  }

  @override
  void dispose() {
    _importGeneration++;
    _activeImport = null;
    _hostCoverageCheck = null;
    _loadGeneration++;
    super.dispose();
  }

  Future<void> _importDisplay() async {
    if (_importing || _saving != 0) return;
    final host = ModalRoute.of(context);
    if (host == null || !host.isCurrent) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    final operation = ++_importGeneration;
    final configured = widget.preferences;
    final store = _store;
    _activeImport = operation;
    setState(() => _importing = true);
    final strings = AppLocalizations.of(context)!;
    bool ownerCurrent() =>
        mounted &&
        _importGeneration == operation &&
        _activeImport == operation &&
        identical(widget.preferences, configured) &&
        host.isActive;
    final labels = {
      ReviewerDisplayPreferences.cardZoomKey: strings.displayCard,
      ReviewerDisplayPreferences.imageZoomKey: strings.displayImage,
      ReviewerDisplayPreferences.answerButtonSizeKey: strings.displayButtons,
      ReviewerDisplayPreferences.keepScreenOnKey: strings.displayAwake,
      ReviewerDisplayPreferences.browserFontKey:
          strings.preferencesBrowserFontSize,
      ReviewerDisplayPreferences.filenamesKey:
          strings.preferencesShowBrowserMediaFilenames,
    };
    var writePhase = false;
    try {
      var pickerCovered = false;
      final pickerAnimation = host.secondaryAnimation;
      void pickerCoverage(AnimationStatus status) {
        if (status != AnimationStatus.dismissed) pickerCovered = true;
      }

      void checkPickerCover() {
        if (!host.isCurrent) pickerCovered = true;
      }

      _hostCoverageCheck = checkPickerCover;
      pickerAnimation?.addStatusListener(pickerCoverage);
      late final DisplayImport capturedInput;
      late final Map<String, Object?> raw;
      try {
        final result = await widget.displayPicker();
        if (!mounted ||
            !ownerCurrent() ||
            !host.isCurrent ||
            pickerCovered ||
            result == null) {
          return;
        }
        capturedInput = result;
        raw = await store.getAll(allowList: displayImportReadKeys);
        if (!mounted || !ownerCurrent() || !host.isCurrent || pickerCovered) {
          return;
        }
      } finally {
        pickerAnimation?.removeStatusListener(pickerCoverage);
        if (identical(_hostCoverageCheck, checkPickerCover)) {
          _hostCoverageCheck = null;
        }
      }
      if (!mounted || !ownerCurrent() || !host.isCurrent || pickerCovered) {
        return;
      }
      final plan = reviewDisplayImport(capturedInput, raw);
      if (capturedInput.total == 0) throw const FormatException();

      // Own this exact DialogRoute. Its secondary animation records any
      // cover/return ABA even when the same settings State is still mounted.
      // Only one confirmation can consume the immutable allowed set.
      var covered = false;
      var consumed = false;
      late final _DisplayPreviewRoute preview;
      preview = _DisplayPreviewRoute(
        context: context,
        themes: InheritedTheme.capture(from: context, to: navigator.context),
        barrierColor:
            DialogTheme.of(context).barrierColor ??
            Theme.of(context).dialogTheme.barrierColor ??
            Colors.black54,
        builder: (dialog) => AlertDialog(
          semanticLabel: strings.displayHeading,
          insetPadding: const EdgeInsets.all(16),
          content: SizedBox(
            width: 420,
            height: MediaQuery.sizeOf(dialog).height * .45,
            child: ListView.builder(
              itemCount: plan.rows.length + 2,
              itemBuilder: (_, index) {
                if (index == 0) {
                  return Semantics(
                    header: true,
                    child: Text(
                      '${strings.displayHeading} · ${plan.allowed.length}',
                      style: Theme.of(dialog).textTheme.titleLarge,
                    ),
                  );
                }
                if (index == 1) {
                  return Text(
                    [
                      for (final key in plan.allowed.keys) labels[key]!,
                      if (capturedInput.unknown > 0)
                        '${strings.displayUnknownKeys} · ${capturedInput.unknown}',
                      if (capturedInput.total - capturedInput.unknown >
                          plan.allowed.length)
                        '${strings.displaySkippedKeys} · ${capturedInput.total - capturedInput.unknown - plan.allowed.length}',
                    ].join('\n'),
                  );
                }
                final row = plan.rows[index - 2];
                final entry = row.entry;
                final reason = switch (row.decision) {
                  ImportDecision.unsupported => strings.displayUnknownKeys,
                  ImportDecision.invalid => strings.displayImportInvalid,
                  ImportDecision.duplicate => strings.displayImportDuplicate,
                  ImportDecision.keep => strings.displayImportKeep,
                  ImportDecision.apply => strings.importDeck,
                };
                final details = [
                  '#${entry.index} ${entry.key} · $reason',
                  if (row.current != null)
                    _DisplayImportText.current(row.current),
                  if (row.current == null &&
                      row.decision == ImportDecision.keep)
                    _DisplayImportText.currentUnavailable,
                  if (row.proposed != null)
                    _DisplayImportText.proposed(row.proposed),
                  if (row.outsideCurrentHiddenRange)
                    _DisplayImportText.legacyHiddenRange,
                ];
                return Text(details.join('\n'));
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (preview.isCurrent) navigator.pop(false);
              },
              child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
            ),
            if (plan.allowed.isNotEmpty)
              FilledButton(
                onPressed: () {
                  if (!ownerCurrent() ||
                      covered ||
                      preview.everCovered ||
                      consumed ||
                      !preview.isCurrent) {
                    if (preview.isCurrent) navigator.pop(false);
                    return;
                  }
                  consumed = true;
                  navigator.pop(true);
                },
                child: Text(strings.importDeck),
              ),
          ],
        ),
      );
      final secondary = preview.secondaryAnimation;
      if (secondary == null) return;
      void observeCoverage(AnimationStatus status) {
        if (status != AnimationStatus.dismissed) covered = true;
      }

      secondary.addStatusListener(observeCoverage);
      bool? confirmed;
      try {
        confirmed = await navigator.push(preview);
        await preview.completed;
      } finally {
        secondary.removeStatusListener(observeCoverage);
      }
      if (!mounted ||
          !ownerCurrent() ||
          !host.isCurrent ||
          covered ||
          preview.everCovered ||
          !consumed ||
          confirmed != true) {
        return;
      }

      writePhase = true;
      var writeCovered = false;
      final writeAnimation = host.secondaryAnimation;
      void checkWriteCover() {
        if (!host.isCurrent) writeCovered = true;
      }

      void writeCoverage(AnimationStatus status) {
        if (status != AnimationStatus.dismissed) writeCovered = true;
      }

      _hostCoverageCheck = checkWriteCover;
      writeAnimation?.addStatusListener(writeCoverage);
      late final DisplayImportResult applied;
      try {
        applied = await applyReviewedDisplayImport(
          store,
          plan,
          isCurrent: () => ownerCurrent() && host.isCurrent && !writeCovered,
        );
      } finally {
        writeAnimation?.removeStatusListener(writeCoverage);
        if (identical(_hostCoverageCheck, checkWriteCover)) {
          _hostCoverageCheck = null;
        }
      }
      if (!mounted || !ownerCurrent() || !host.isCurrent || writeCovered) {
        return;
      }
      if (applied.reviewRequired) {
        await _showDisplayImportResult(store, applied, labels, ownerCurrent);
      } else {
        final count = applied.count(DisplayImportState.confirmed);
        final kept = applied.count(DisplayImportState.kept);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              [
                strings.importComplete('${strings.displayHeading} · $count'),
                if (kept > 0) '${strings.displayImportKeep}: $kept',
              ].join('\n'),
            ),
          ),
        );
      }
    } on Object {
      if (mounted && ownerCurrent() && host.isCurrent) {
        // Generic parse/picker failure is pre-write. A failure after
        // dispatch must never encourage a whole-file replay.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              writePhase
                  ? _DisplayImportText.unconfirmed
                  : strings.importFailed,
            ),
          ),
        );
      }
    } finally {
      if (mounted && _activeImport == operation) {
        setState(() {
          _activeImport = null;
          _importing = false;
          if (_importGeneration == operation &&
              identical(widget.preferences, configured) &&
              host.isCurrent) {
            _loading = _load(
              importStore: store,
              importCurrent: () =>
                  mounted &&
                  _importGeneration == operation &&
                  identical(widget.preferences, configured),
            );
          }
        });
      }
    }
  }

  Future<void> _showDisplayImportResult(
    SharedPreferencesAsync store,
    DisplayImportResult result,
    Map<String, String> labels,
    bool Function() ownerCurrent,
  ) async {
    if (!mounted || !ownerCurrent()) return;
    var rows = result.outcomes;
    var reading = false;
    var reviewUnavailable = false;
    final strings = AppLocalizations.of(context)!;
    String statusLabel(DisplayImportState state) =>
        state == DisplayImportState.kept
        ? strings.displayImportKeep
        : _DisplayImportText.label(state);
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, setDialog) => AlertDialog(
          key: const ValueKey('display-import-result-summary'),
          title: Text(strings.displayHeading),
          content: SizedBox(
            width: 420,
            height: MediaQuery.sizeOf(dialog).height * .45,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final state in DisplayImportState.values)
                    if (result.count(state) != 0)
                      Text(
                        '${statusLabel(state)}: ${result.count(state)}',
                        key: ValueKey(
                          'display-import-result-${_DisplayImportText.slug(state)}-count',
                        ),
                      ),
                  if (result.stopped)
                    const Text(_DisplayImportText.noFurtherWrites),
                  if (reviewUnavailable)
                    const Text(_DisplayImportText.currentUnavailable),
                  for (final row in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(labels[row.key]!),
                          Text(
                            statusLabel(row.state),
                            key: ValueKey(
                              'display-import-result:${row.key}:${_DisplayImportText.slug(row.state)}',
                            ),
                          ),
                          Text(_DisplayImportText.proposed(row.proposed)),
                          Text(
                            row.currentRead
                                ? _DisplayImportText.current(row.current)
                                : _DisplayImportText.currentUnavailable,
                            key: ValueKey(
                              'display-import-result-current:${row.key}',
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              key: const ValueKey('display-import-result-review'),
              onPressed: reading || !ownerCurrent()
                  ? null
                  : () async {
                      final route = ModalRoute.of(dialog);
                      bool current() =>
                          ownerCurrent() &&
                          dialog.mounted &&
                          route?.isCurrent == true;
                      if (!current()) return;
                      setDialog(() => reading = true);
                      final values = await readReviewedDisplayValues(
                        store,
                        result,
                        isCurrent: current,
                      );
                      if (!dialog.mounted || !current()) return;
                      setDialog(() {
                        reading = false;
                        reviewUnavailable = values == null;
                        if (values != null) {
                          rows = values;
                        } else {
                          rows = [
                            for (final row in rows)
                              (
                                key: row.key,
                                proposed: row.proposed,
                                state: row.state,
                                current: null,
                                currentRead: false,
                              ),
                          ];
                        }
                      });
                    },
              child: const Text(_DisplayImportText.reviewCurrent),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(MaterialLocalizations.of(dialog).closeButtonLabel),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _load({
    SharedPreferencesAsync? importStore,
    bool Function()? importCurrent,
  }) async {
    final load = ++_loadGeneration;
    bool current() =>
        mounted && load == _loadGeneration && (importCurrent?.call() ?? true);
    if (!current()) return;
    try {
      final values = ReviewerDisplayPreferences.withLegacyFallbacks(
        await (importStore ?? _store).getAll(
          allowList: {
            _themeKey,
            _languageKey,
            _browserFontSizeKey,
            _showBrowserMediaFilenamesKey,
            ...ReviewerInputPreferences.preferenceKeys,
            ...ReviewerDisplayPreferences.preferenceKeys,
            ...ReviewerDisplayPreferences.legacyPreferenceKeys,
          },
        ),
      );
      if (!current()) return;
      final settings = ReviewerInputPreferences.fromValues(values);
      final collection = widget.studyPreferences;
      final audio = collection == null
          ? settings.showAudioPlayButtons
          : await collection.tryReadAudioButtons();
      if (!current()) return;
      setState(() {
        _loadError = null;
        final display = ReviewerDisplayPreferences.fromValues(values);
        _awake = display.keepScreenOn;
        _sizes[ReviewerDisplayPreferences.cardZoomKey] = display.cardZoom
            .toDouble();
        _sizes[ReviewerDisplayPreferences.imageZoomKey] = display.imageZoom
            .toDouble();
        _sizes[ReviewerDisplayPreferences.answerButtonSizeKey] = display
            .answerButtonSize
            .toDouble();
        _themeMode = _themeModeFrom(values[_themeKey]);
        _language = values[_languageKey] is String
            ? values[_languageKey] as String
            : '';
        _gestureCornerTouch = settings.gestureCornerTouch;
        _gesturesEnabled = settings.gesturesEnabled;
        _audioAvailable = audio != null;
        _showAudioPlayButtons = audio ?? true;
        _showAnswerButtons = settings.showAnswerButtons;
        _hideHardAndEasy = settings.hideHardAndEasy;
        _centerVertically = settings.centerVertically;
        _answerButtonPosition = settings.answerButtonPosition;
        _showTopbar = settings.showTopbar;
        _swipeSensitivity = settings.swipeSensitivity.toDouble();
        _doubleTapTimeout = settings.doubleTapTimeout.toDouble();
        final browserFontSize = values[_browserFontSizeKey];
        _browserFontSize = (browserFontSize is int ? browserFontSize : 100)
            .clamp(10, 200)
            .toDouble();
        _showBrowserMediaFilenames =
            values[_showBrowserMediaFilenamesKey] is bool
            ? values[_showBrowserMediaFilenamesKey] as bool
            : false;
      });
    } on Object catch (error) {
      if (current()) {
        setState(
          () => _loadError = importStore == null
              ? error.toString()
              : _DisplayImportText.currentUnavailable,
        );
      }
    }
  }

  Future<void> _save(
    String key,
    Object value, {
    required VoidCallback afterSave,
  }) async {
    if (_importing) return;
    _saving++;
    setState(() => _saveError = null);
    try {
      final collection = widget.studyPreferences;
      if (collection != null &&
          key == ReviewerInputPreferences.showAudioPlayButtonsKey) {
        await collection.saveAudioButtons(value as bool);
        if (mounted) setState(afterSave);
        return;
      }
      switch (value) {
        case bool value:
          await _store.setBool(key, value);
          if (await _store.getBool(key) != value) {
            throw StateError('Saved preference did not read back.');
          }
        case int value:
          await _store.setInt(key, value);
          if (await _store.getInt(key) != value) {
            throw StateError('Saved preference did not read back.');
          }
        case String value:
          await _store.setString(key, value);
          if (await _store.getString(key) != value) {
            throw StateError('Saved preference did not read back.');
          }
      }
      if (mounted) setState(afterSave);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saveError = error.toString());
      await _load();
    } finally {
      if (mounted) setState(() => _saving--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: strings.back,
          onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: _query == null
            ? Text(strings.preferencesTitle)
            : TextField(
                autofocus: true,
                decoration: InputDecoration(hintText: strings.search),
                onChanged: (text) =>
                    setState(() => _query = text.trim().toLowerCase()),
              ),
        actions: [
          IconButton(
            tooltip: _query == null ? strings.search : strings.closeSearch,
            icon: Icon(_query == null ? Icons.search : Icons.close),
            onPressed: () =>
                setState(() => _query = _query == null ? '' : null),
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _loading,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: Semantics(
                label: strings.preferencesLoading,
                child: const CircularProgressIndicator(),
              ),
            );
          }
          if (_loadError != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(strings.preferencesLoadFailed(_loadError!)),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(() {
                        _loadError = null;
                        _loading = _load();
                      }),
                      child: Text(strings.tryAgain),
                    ),
                  ],
                ),
              ),
            );
          }
          if (_importing) {
            return Center(child: Text(strings.importInProgress));
          }
          final importLabel =
              '${strings.importDeck} · ${strings.displayHeading} (XML)';
          final query = _query ?? '';
          final results = <Widget>[];
          void section(List<String> labels, List<Widget> items) {
            if (query.isNotEmpty &&
                !labels.any((label) => label.toLowerCase().contains(query))) {
              return;
            }
            if (results.isNotEmpty) results.add(const SizedBox(height: 24));
            results.addAll(items);
          }

          section(
            [
              strings.preferencesGeneral,
              strings.preferencesTheme,
              strings.preferencesThemeSystem,
              strings.preferencesThemeLight,
              strings.preferencesThemeDark,
              strings.preferencesLanguage,
              strings.preferencesLanguageSystem,
              ...AppLocalizations.supportedLocales.map(_languageTag),
              if (widget.backupFlows != null && widget.studyPreferences != null)
                strings.studySettings,
              if (widget.backupFlows case final flows?) ...[
                strings.backupHistoryTitle,
                flows.isBrowserLocal
                    ? strings.backupWebSummary
                    : strings.backupHistorySummary,
              ],
            ],
            [
              Text(
                strings.preferencesGeneral,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              _themeDropdown(strings),
              const SizedBox(height: 8),
              _languageDropdown(strings),
              if (widget.backupFlows != null) ...[
                if (widget.studyPreferences case final settings?)
                  ListTile(
                    title: Text(strings.studySettings),
                    leading: const Icon(Icons.schedule),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => StudyPreferencesScreen(
                          settings: settings,
                          flows: widget.backupFlows!,
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 12),
                ListTile(
                  key: const ValueKey('backup-history-entry'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.backup_outlined),
                  title: Text(strings.backupHistoryTitle),
                  subtitle: Text(
                    widget.backupFlows!.isBrowserLocal
                        ? strings.backupWebSummary
                        : strings.backupHistorySummary,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BackupHistoryScreen(
                        flows: widget.backupFlows!,
                        onRestoreCompleted: () async {
                          try {
                            await widget.onBackupRestoreCompleted?.call();
                          } finally {
                            if (mounted) {
                              setState(() {
                                _loading = _load();
                              });
                            }
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
          section(
            [
              strings.preferencesReviewer,
              strings.controlsTitle,
              strings.preferencesShowAudioPlayButtons,
              strings.preferencesShowAudioPlayButtonsSummary,
              strings.preferencesShowAnswerButtons,
              strings.preferencesHideHardAndEasy,
            ],
            [
              Text(
                strings.preferencesReviewer,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              ListTile(
                title: Text(strings.controlsTitle),
                leading: const Icon(Icons.keyboard),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReviewerControls(store: _store),
                  ),
                ),
              ),
              SwitchListTile(
                key: const ValueKey('show-audio-play-buttons'),
                contentPadding: EdgeInsets.zero,
                title: Text(strings.preferencesShowAudioPlayButtons),
                subtitle: Text(
                  _audioAvailable
                      ? strings.preferencesShowAudioPlayButtonsSummary
                      : strings.preferencesLoadFailed(
                          strings.preferencesShowAudioPlayButtons,
                        ),
                ),
                value: _showAudioPlayButtons,
                onChanged: !_audioAvailable
                    ? null
                    : (value) => _save(
                        ReviewerInputPreferences.showAudioPlayButtonsKey,
                        value,
                        afterSave: () => _showAudioPlayButtons = value,
                      ),
              ),
              SwitchListTile(
                key: const ValueKey('show-answer-buttons'),
                contentPadding: EdgeInsets.zero,
                title: Text(strings.preferencesShowAnswerButtons),
                value: _showAnswerButtons,
                onChanged: (value) => _save(
                  ReviewerInputPreferences.showAnswerButtonsKey,
                  value,
                  afterSave: () => _showAnswerButtons = value,
                ),
              ),
              SwitchListTile(
                key: const ValueKey('hide-hard-and-easy'),
                contentPadding: EdgeInsets.zero,
                title: Text(strings.preferencesHideHardAndEasy),
                value: _hideHardAndEasy,
                onChanged: !_showAnswerButtons
                    ? null
                    : (value) => _save(
                        ReviewerInputPreferences.hideHardAndEasyKey,
                        value,
                        afterSave: () => _hideHardAndEasy = value,
                      ),
              ),
            ],
          );
          section(
            [
              strings.preferencesControls,
              strings.preferencesGestures,
              strings.preferencesGesturesSummary,
              strings.preferencesCenterVertically,
              strings.preferencesAnswerButtonPosition,
              strings.preferencesPositionTop,
              strings.preferencesPositionBottom,
              strings.preferencesPositionHidden,
              strings.preferencesShowTopbar,
              strings.preferencesCornerGestures,
              strings.preferencesCornerGesturesSummary,
              strings.preferencesSwipeSensitivity,
            ],
            [
              Text(
                strings.preferencesControls,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              SwitchListTile(
                key: const ValueKey('gestures-enabled'),
                contentPadding: EdgeInsets.zero,
                title: Text(strings.preferencesGestures),
                subtitle: Text(strings.preferencesGesturesSummary),
                value: _gesturesEnabled,
                onChanged: (value) => _save(
                  ReviewerInputPreferences.gesturesEnabledKey,
                  value,
                  afterSave: () => _gesturesEnabled = value,
                ),
              ),
              SwitchListTile(
                key: const ValueKey('center-vertically'),
                contentPadding: EdgeInsets.zero,
                title: Text(strings.preferencesCenterVertically),
                value: _centerVertically,
                onChanged: (value) => _save(
                  ReviewerInputPreferences.centerVerticallyKey,
                  value,
                  afterSave: () => _centerVertically = value,
                ),
              ),
              DropdownButtonFormField<String>(
                key: const ValueKey('answer-button-position'),
                initialValue: _answerButtonPosition,
                isExpanded: true,
                itemHeight: null,
                decoration: InputDecoration(
                  labelText: strings.preferencesAnswerButtonPosition,
                ),
                items: [
                  DropdownMenuItem(
                    value: 'top',
                    child: Text(strings.preferencesPositionTop),
                  ),
                  DropdownMenuItem(
                    value: 'bottom',
                    child: Text(strings.preferencesPositionBottom),
                  ),
                  DropdownMenuItem(
                    value: 'none',
                    child: Text(strings.preferencesPositionHidden),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  _save(
                    ReviewerInputPreferences.answerButtonPositionKey,
                    value,
                    afterSave: () => _answerButtonPosition = value,
                  );
                },
              ),
              SwitchListTile(
                key: const ValueKey('show-topbar'),
                contentPadding: EdgeInsets.zero,
                title: Text(strings.preferencesShowTopbar),
                value: _showTopbar,
                onChanged: (value) => _save(
                  ReviewerInputPreferences.showTopbarKey,
                  value,
                  afterSave: () => _showTopbar = value,
                ),
              ),
              SwitchListTile(
                key: const ValueKey('gesture-corner-touch'),
                contentPadding: EdgeInsets.zero,
                title: Text(strings.preferencesCornerGestures),
                subtitle: Text(strings.preferencesCornerGesturesSummary),
                value: _gestureCornerTouch,
                onChanged: !_gesturesEnabled
                    ? null
                    : (value) => _save(
                        ReviewerInputPreferences.gestureCornerTouchKey,
                        value,
                        afterSave: () => _gestureCornerTouch = value,
                      ),
              ),
              _slider(
                key: const ValueKey('swipe-sensitivity'),
                label: strings.preferencesSwipeSensitivity,
                value: _swipeSensitivity,
                minimum: ReviewerInputPreferences.minimumSwipeSensitivity,
                maximum: ReviewerInputPreferences.maximumSwipeSensitivity,
                divisions: 16,
                format: (value) => '${value.round()}%',
                onChanged: !_gesturesEnabled
                    ? null
                    : (value) => setState(() => _swipeSensitivity = value),
                onChangeEnd: !_gesturesEnabled
                    ? null
                    : (value) => _save(
                        ReviewerInputPreferences.swipeSensitivityKey,
                        value.round(),
                        afterSave: () => _swipeSensitivity = value,
                      ),
              ),
            ],
          );
          section(
            [
              strings.preferencesAccessibility,
              strings.preferencesDoubleTapTimeout,
            ],
            [
              Text(
                strings.preferencesAccessibility,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              _slider(
                key: const ValueKey('double-tap-timeout'),
                label: strings.preferencesDoubleTapTimeout,
                value: _doubleTapTimeout,
                minimum: ReviewerInputPreferences.minimumDoubleTapTimeout,
                maximum: ReviewerInputPreferences.maximumDoubleTapTimeout,
                divisions: 100,
                format: (value) => '${value.round()} ms',
                onChanged: (value) => setState(() => _doubleTapTimeout = value),
                onChangeEnd: (value) => _save(
                  ReviewerInputPreferences.doubleTapTimeoutKey,
                  value.round(),
                  afterSave: () => _doubleTapTimeout = value,
                ),
              ),
            ],
          );
          section(
            [
              strings.preferencesBrowser,
              strings.preferencesShowBrowserMediaFilenames,
              strings.preferencesBrowserFontSize,
              strings.displayHeading,
              importLabel,
              strings.displayCard,
              strings.displayImage,
              strings.displayButtons,
              strings.displayDefault,
              strings.displayAwake,
              strings.displayAwakeHelp,
            ],
            [
              Text(
                strings.preferencesBrowser,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              SwitchListTile(
                key: const ValueKey('show-browser-media-filenames'),
                contentPadding: EdgeInsets.zero,
                title: Text(strings.preferencesShowBrowserMediaFilenames),
                value: _showBrowserMediaFilenames,
                onChanged: (value) => _save(
                  _showBrowserMediaFilenamesKey,
                  value,
                  afterSave: () => _showBrowserMediaFilenames = value,
                ),
              ),
              _slider(
                key: const ValueKey('browser-font-size'),
                label: strings.preferencesBrowserFontSize,
                value: _browserFontSize,
                minimum: 10,
                maximum: 200,
                divisions: 19,
                format: (value) => '${value.round()}%',
                onChanged: (value) => setState(() => _browserFontSize = value),
                onChangeEnd: (value) => _save(
                  _browserFontSizeKey,
                  value.round(),
                  afterSave: () => _browserFontSize = value,
                ),
              ),
              ExpansionTile(
                key: ValueKey(query),
                initiallyExpanded: query.isNotEmpty,
                title: Text(strings.displayHeading),
                children: [
                  ListTile(
                    title: Text(importLabel),
                    onTap: _importing || _saving != 0 ? null : _importDisplay,
                  ),
                  for (final item in [
                    (
                      ReviewerDisplayPreferences.cardZoomKey,
                      strings.displayCard,
                      ReviewerDisplayPreferences.minimumCardZoom,
                      ReviewerDisplayPreferences.maximumCardZoom,
                    ),
                    (
                      ReviewerDisplayPreferences.imageZoomKey,
                      strings.displayImage,
                      ReviewerDisplayPreferences.minimumImageZoom,
                      ReviewerDisplayPreferences.maximumImageZoom,
                    ),
                    (
                      ReviewerDisplayPreferences.answerButtonSizeKey,
                      strings.displayButtons,
                      ReviewerDisplayPreferences.minimumButtonSize,
                      ReviewerDisplayPreferences.maximumButtonSize,
                    ),
                  ])
                    Row(
                      children: [
                        Expanded(
                          child: _slider(
                            key: ValueKey(item.$1),
                            label: item.$2,
                            value: _sizes[item.$1] ?? 100,
                            minimum: item.$3,
                            maximum: item.$4,
                            divisions: (item.$4 - item.$3) ~/ 10,
                            format: (v) => '${v.round()}%',
                            onChanged: (v) =>
                                setState(() => _sizes[item.$1] = v),
                            onChangeEnd: (v) => _save(
                              item.$1,
                              v.round(),
                              afterSave: () => _sizes[item.$1] = v,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '${item.$2} – ${strings.displayDefault}',
                          icon: const Icon(Icons.restore),
                          onPressed: () => _save(
                            item.$1,
                            100,
                            afterSave: () => _sizes[item.$1] = 100,
                          ),
                        ),
                      ],
                    ),
                  SwitchListTile(
                    title: Text(strings.displayAwake),
                    subtitle: Text(strings.displayAwakeHelp),
                    value: _awake,
                    onChanged: (v) => _save(
                      ReviewerDisplayPreferences.keepScreenOnKey,
                      v,
                      afterSave: () => _awake = v,
                    ),
                  ),
                ],
              ),
            ],
          );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ...results,
              if (results.isEmpty) Center(child: Text('${strings.search} · 0')),
              if (_saveError case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    strings.preferencesSaveFailed(error),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _themeDropdown(
    AppLocalizations strings,
  ) => DropdownButtonFormField<String>(
    key: const ValueKey('app-theme'),
    initialValue: _themeValue(_themeMode),
    isExpanded: true,
    decoration: InputDecoration(labelText: strings.preferencesTheme),
    items: [
      DropdownMenuItem(value: '0', child: Text(strings.preferencesThemeSystem)),
      DropdownMenuItem(value: '1', child: Text(strings.preferencesThemeLight)),
      DropdownMenuItem(value: '2', child: Text(strings.preferencesThemeDark)),
    ],
    onChanged: (value) {
      if (value == null) return;
      final mode = _themeModeFrom(value);
      _save(
        _themeKey,
        value,
        afterSave: () {
          _themeMode = mode;
          widget.onThemeModeChanged?.call(mode);
        },
      );
    },
  );

  Widget _languageDropdown(AppLocalizations strings) {
    final locales = AppLocalizations.supportedLocales;
    final supportedTags = locales.map(_languageTag).toSet();
    final selection = supportedTags.contains(_language) ? _language : '';
    return DropdownButtonFormField<String>(
      key: const ValueKey('app-language'),
      initialValue: selection,
      isExpanded: true,
      decoration: InputDecoration(labelText: strings.preferencesLanguage),
      items: [
        DropdownMenuItem(
          key: const ValueKey('language-option-system'),
          value: '',
          child: Text(strings.preferencesLanguageSystem),
        ),
        for (final locale in locales)
          DropdownMenuItem(
            key: ValueKey('language-option-${_languageTag(locale)}'),
            value: _languageTag(locale),
            child: Text(_languageTag(locale)),
          ),
      ],
      onChanged: (value) {
        if (value == null) return;
        final locale = locales
            .where((item) => _languageTag(item) == value)
            .firstOrNull;
        _save(
          _languageKey,
          value,
          afterSave: () {
            _language = value;
            widget.onLocaleChanged?.call(locale);
          },
        );
      },
    );
  }

  Widget _slider({
    required Key key,
    required String label,
    required double value,
    required int minimum,
    required int maximum,
    required int divisions,
    required String Function(double value) format,
    required ValueChanged<double>? onChanged,
    required ValueChanged<double>? onChangeEnd,
  }) => Column(
    key: key,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$label: ${format(value)}'),
      MergeSemantics(
        child: Semantics(
          label: label,
          value: format(value),
          child: Slider(
            semanticFormatterCallback: format,
            value: value.clamp(minimum.toDouble(), maximum.toDouble()),
            min: minimum.toDouble(),
            max: maximum.toDouble(),
            divisions: divisions,
            label: format(value),
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ),
      ),
    ],
  );
}

ThemeMode _themeModeFrom(Object? value) => switch (value) {
  '1' => ThemeMode.light,
  '2' => ThemeMode.dark,
  _ => ThemeMode.system,
};

String _themeValue(ThemeMode value) => switch (value) {
  ThemeMode.light => '1',
  ThemeMode.dark => '2',
  ThemeMode.system => '0',
};

String _languageTag(Locale locale) =>
    locale.toLanguageTag().replaceAll('_', '-');
