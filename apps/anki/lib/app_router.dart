/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:flutter/material.dart';

import 'app_config.dart';
import 'app_services.dart';
import 'l10n/app_localizations.dart';
import 'l10n/app_localization_delegates.dart';
import 'startup_shell.dart';

/// Application routes shared by all Flutter targets.
final class AppRouter extends StatelessWidget {
  const AppRouter({this.config = const AppConfig(), this.services, super.key});

  static const homeRoute = '/';

  final AppConfig config;
  final AppServices? services;

  @override
  Widget build(BuildContext context) {
    const unconfigured = UnconfiguredAppServices();
    return MaterialApp(
      restorationScopeId: 'anki-app',
      title: config.appName,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: StartupShell(
        config: config,
        services:
            services ??
            AppServices(startup: unconfigured, profiles: unconfigured),
      ),
    );
  }
}
