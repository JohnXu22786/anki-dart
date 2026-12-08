/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_config.dart';
import 'app_services.dart';
import 'l10n/app_localizations.dart';
import 'l10n/app_localization_delegates.dart';
import 'startup_shell.dart';

/// Application routes shared by all Flutter targets.
final class AppRouter extends StatefulWidget {
  const AppRouter({this.config = const AppConfig(), this.services, super.key});

  static const homeRoute = '/';

  final AppConfig config;
  final AppServices? services;

  @override
  State<AppRouter> createState() => _AppRouterState();
}

final class _AppRouterState extends State<AppRouter> {
  ThemeMode _themeMode = ThemeMode.system;
  Locale? _locale;

  @override
  void initState() {
    super.initState();
    _restoreGlobalPreferences();
  }

  Future<void> _restoreGlobalPreferences() async {
    try {
      final values = await SharedPreferencesAsync().getAll(
        allowList: const {'appTheme', 'language'},
      );
      if (!mounted) return;
      final theme = switch (values['appTheme']) {
        '1' => ThemeMode.light,
        '2' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      final language = values['language'];
      final locale = language is! String || language.isEmpty
          ? null
          : AppLocalizations.supportedLocales
                .where((candidate) => _languageTag(candidate) == language)
                .firstOrNull;
      setState(() {
        _themeMode = theme;
        _locale = locale;
      });
    } on Object {
      // Keep system appearance and locale active if storage is temporarily
      // unavailable; opening Preferences exposes the read error and retry.
    }
  }

  void _setThemeMode(ThemeMode mode) => setState(() => _themeMode = mode);

  void _setLocale(Locale? locale) => setState(() => _locale = locale);

  @override
  Widget build(BuildContext context) {
    const unconfigured = UnconfiguredAppServices();
    return MaterialApp(
      restorationScopeId: 'anki-app',
      title: widget.config.appName,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: _themeMode,
      locale: _locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: StartupShell(
        config: widget.config,
        services:
            widget.services ??
            AppServices(startup: unconfigured, profiles: unconfigured),
        onThemeModeChanged: _setThemeMode,
        onLocaleChanged: _setLocale,
      ),
    );
  }
}

String _languageTag(Locale locale) =>
    locale.toLanguageTag().replaceAll('_', '-');
