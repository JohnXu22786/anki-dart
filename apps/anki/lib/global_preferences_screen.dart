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

  Future<void> _importDisplay() async {
    if (_importing || _saving != 0) return;
    setState(() => _importing = true);
    final strings = AppLocalizations.of(context)!;
    try {
      final result = await widget.displayPicker();
      if (!mounted || result == null) return;
      final values = result.values;
      final labels = {
        ReviewerDisplayPreferences.cardZoomKey: strings.displayCard,
        ReviewerDisplayPreferences.imageZoomKey: strings.displayImage,
        ReviewerDisplayPreferences.answerButtonSizeKey: strings.displayButtons,
        ReviewerDisplayPreferences.keepScreenOnKey: strings.displayAwake,
        ReviewerDisplayPreferences.browserFontKey: strings.preferencesBrowserFontSize,
        ReviewerDisplayPreferences.filenamesKey: strings.preferencesShowBrowserMediaFilenames,
      };
      final incoming = ReviewerDisplayPreferences.withLegacyFallbacks(values);
      final current = ReviewerDisplayPreferences.withLegacyFallbacks(
        await _store.getAll(allowList: {
          ...ReviewerDisplayPreferences.preferenceKeys,
          ...ReviewerDisplayPreferences.legacyPreferenceKeys,
        }),
      );
      if (!mounted) return;
      final pending = labels.keys.where(
        (key) => incoming.containsKey(key) && !current.containsKey(key),
      ).toList();
      final decisions = displayDecisions(result, current);
      if (result.total == 0) throw const FormatException();
      {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            semanticLabel: strings.displayHeading,
            insetPadding: const EdgeInsets.all(16),
            content: SizedBox(
              width: 420,
              height: MediaQuery.sizeOf(dialog).height * .45,
              child: ListView.builder(
                itemCount: result.entries.length + 2,
                itemBuilder: (_, index) {
                  if (index == 0) {
                    return Semantics(
                      header: true,
                      child: Text(
                        '${strings.displayHeading} · ${pending.length}',
                        style: Theme.of(dialog).textTheme.titleLarge,
                      ),
                    );
                  }
                  if (index == 1) {
                    return Text([
                      for (final key in pending) labels[key]!,
                      if (result.unknown > 0)
                        '${strings.displayUnknownKeys} · ${result.unknown}',
                      if (result.total - result.unknown > pending.length)
                        '${strings.displaySkippedKeys} · ${result.total - result.unknown - pending.length}',
                    ].join('\n'));
                  }
                  final entry = result.entries[index - 2];
                  final reason = switch (decisions[entry]!) {
                    ImportDecision.unsupported => strings.displayUnknownKeys,
                    ImportDecision.invalid => strings.displayImportInvalid,
                    ImportDecision.duplicate => strings.displayImportDuplicate,
                    ImportDecision.keep => strings.displayImportKeep,
                    ImportDecision.apply => strings.importDeck,
                  };
                  return Text('#${entry.index} ${entry.key} · $reason');
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
              ),
              if (pending.isNotEmpty) FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(strings.importDeck),
              ),
            ],
          ),
        );
        if (!mounted || confirmed != true) return;
      }
      final count = pending.isEmpty
          ? 0
          : await importDisplayPreferences(_store, values);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strings.importComplete('${strings.displayHeading} · $count'),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.importFailed)));
      }
    } finally {
      if (mounted) {
        setState(() {
          _importing = false;
          _loading = _load();
        });
      }
    }
  }

  Future<void> _load() async {
    try {
      final values = ReviewerDisplayPreferences.withLegacyFallbacks(await _store.getAll(
        allowList: {
          _themeKey,
          _languageKey,
          _browserFontSizeKey,
          _showBrowserMediaFilenamesKey,
          ...ReviewerInputPreferences.preferenceKeys,
          ...ReviewerDisplayPreferences.preferenceKeys,
          ...ReviewerDisplayPreferences.legacyPreferenceKeys,
        },
      ));
      final settings = ReviewerInputPreferences.fromValues(values);
      final collection = widget.studyPreferences;
      final audio = collection == null
          ? settings.showAudioPlayButtons
          : await collection.tryReadAudioButtons();
      if (!mounted) return;
      setState(() {
        _loadError = null;
        final display = ReviewerDisplayPreferences.fromValues(
          values,
        );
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
      if (mounted) setState(() => _loadError = error.toString());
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
