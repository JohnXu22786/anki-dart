/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:flutter/widgets.dart' show Locale;

import 'l10n/app_localizations.dart';

/// Resolves device locales the same way the app does when it has no match.
Locale resolveReviewReminderLocale(Locale locale) =>
    AppLocalizations.delegate.isSupported(locale)
    ? locale
    : AppLocalizations.supportedLocales.first;

AppLocalizations reviewReminderLocalizationsFor(Locale locale) =>
    lookupAppLocalizations(resolveReviewReminderLocale(locale));
