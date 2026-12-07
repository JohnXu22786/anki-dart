/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_localizations.dart';

/// Keeps framework widgets usable when an app translation has no framework
/// equivalent. App-owned messages still resolve in their requested locale.
const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  _CupertinoLocalizationsFallbackDelegate(),
  _MaterialLocalizationsFallbackDelegate(),
  _WidgetsLocalizationsFallbackDelegate(),
];

final class _CupertinoLocalizationsFallbackDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _CupertinoLocalizationsFallbackDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    final supported = GlobalCupertinoLocalizations.delegate.isSupported(locale);
    return GlobalCupertinoLocalizations.delegate.load(
      supported ? locale : const Locale('en'),
    );
  }

  @override
  bool shouldReload(_CupertinoLocalizationsFallbackDelegate old) => false;
}

final class _MaterialLocalizationsFallbackDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _MaterialLocalizationsFallbackDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    final supported = GlobalMaterialLocalizations.delegate.isSupported(locale);
    return GlobalMaterialLocalizations.delegate.load(
      supported ? locale : const Locale('en'),
    );
  }

  @override
  bool shouldReload(_MaterialLocalizationsFallbackDelegate old) => false;
}

final class _WidgetsLocalizationsFallbackDelegate
    extends LocalizationsDelegate<WidgetsLocalizations> {
  const _WidgetsLocalizationsFallbackDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<WidgetsLocalizations> load(Locale locale) {
    final supported = GlobalWidgetsLocalizations.delegate.isSupported(locale);
    return GlobalWidgetsLocalizations.delegate.load(
      supported ? locale : const Locale('en'),
    );
  }

  @override
  bool shouldReload(_WidgetsLocalizationsFallbackDelegate old) => false;
}
