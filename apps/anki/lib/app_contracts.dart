/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:convert';

import 'package:anki_dart/profile_onboarding.dart';
import 'package:anki_dart/anki_dart.dart'
    show
        BrowserLaunchDeepLink,
        BrowserLaunchOption,
        BrowserLaunchScrollToCard,
        BrowserLaunchSearchQueryJs,
        BrowserLaunchSystemContextMenu,
        browserLaunchOptionFromInput,
        browserLaunchOptionFromUriString;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;

/// One already-decoded request to open Card Browser from a platform host.
///
/// Android Intent extraction and URI acquisition remain in the host adapter;
/// [fromInput] applies the shared source-ordered launch-option projection.
final class AppBrowserLaunchRequest {
  const AppBrowserLaunchRequest({required this.option, this.launchDeckId});

  final BrowserLaunchOption option;
  final Int64? launchDeckId;

  static AppBrowserLaunchRequest? fromInput({
    String? deepLinkUri,
    String? deepLinkSearch,
    String? searchQueryJs,
    bool allDecks = false,
    int? cardId,
    bool actionIsProcessText = false,
    String? processTextSearch,
    Int64? launchDeckId,
  }) {
    final option = deepLinkUri == null
        ? browserLaunchOptionFromInput(
            deepLinkSearch: deepLinkSearch,
            searchQueryJs: searchQueryJs,
            allDecks: allDecks,
            cardId: cardId,
            actionIsProcessText: actionIsProcessText,
            processTextSearch: processTextSearch,
          )
        : browserLaunchOptionFromUriString(
            deepLinkUri: deepLinkUri,
            searchQueryJs: searchQueryJs,
            allDecks: allDecks,
            cardId: cardId,
            actionIsProcessText: actionIsProcessText,
            processTextSearch: processTextSearch,
          );
    return option == null
        ? null
        : AppBrowserLaunchRequest(option: option, launchDeckId: launchDeckId);
  }

  /// Encodes only the typed app request needed to restore the pending route.
  String serialize() => jsonEncode({
    'launchDeckId': launchDeckId?.toString(),
    'option': switch (option) {
      BrowserLaunchDeepLink(:final search) => {
        'type': 'deepLink',
        'search': search,
      },
      BrowserLaunchSearchQueryJs(:final search, :final allDecks) => {
        'type': 'searchQueryJs',
        'search': search,
        'allDecks': allDecks,
      },
      BrowserLaunchScrollToCard(:final cardId) => {
        'type': 'scrollToCard',
        'cardId': cardId.toString(),
      },
      BrowserLaunchSystemContextMenu(:final search) => {
        'type': 'processText',
        'search': search,
      },
    },
  });

  /// Decodes saved route state; malformed or unknown values are ignored.
  static AppBrowserLaunchRequest? tryDeserialize(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic> ||
          decoded['option'] is! Map<String, dynamic>) {
        return null;
      }
      final optionMap = decoded['option'] as Map<String, dynamic>;
      final option = switch (optionMap['type']) {
        'deepLink' when optionMap['search'] is String => BrowserLaunchDeepLink(
          optionMap['search'] as String,
        ),
        'searchQueryJs'
            when optionMap['search'] is String &&
                optionMap['allDecks'] is bool =>
          BrowserLaunchSearchQueryJs(
            optionMap['search'] as String,
            allDecks: optionMap['allDecks'] as bool,
          ),
        'scrollToCard' when optionMap['cardId'] is String =>
          BrowserLaunchScrollToCard(int.parse(optionMap['cardId'] as String)),
        'processText' when optionMap['search'] is String =>
          BrowserLaunchSystemContextMenu(optionMap['search'] as String),
        _ => null,
      };
      if (option == null) return null;
      final rawDeckId = decoded['launchDeckId'];
      final deckId = rawDeckId == null
          ? null
          : Int64.parseInt(rawDeckId as String);
      return AppBrowserLaunchRequest(option: option, launchDeckId: deckId);
    } on Object {
      return null;
    }
  }
}

/// Supplies the single pending native-to-Flutter Card Browser launch request.
///
/// The shell calls this only after startup, active-profile and collection
/// initialization complete. A host keeps the request pending until this call.
abstract interface class AppRouteRequestSource {
  Future<AppBrowserLaunchRequest?> takePendingBrowserLaunchRequest();
}

/// Delivers reminder notification taps from the platform notification adapter.
///
/// The source keeps a cold-start tap available until the shell is ready. The
/// payload remains opaque here so platform details stay outside shared Dart.
abstract interface class AppReminderTapSource {
  void setOnReminderTap(void Function(String? payload)? callback);

  Future<String?> takePendingReminderTap();
}

final class NoAppReminderTapSource implements AppReminderTapSource {
  const NoAppReminderTapSource();

  @override
  void setOnReminderTap(void Function(String? payload)? callback) {}

  @override
  Future<String?> takePendingReminderTap() async => null;
}

final class NoAppRouteRequestSource implements AppRouteRequestSource {
  const NoAppRouteRequestSource();

  @override
  Future<AppBrowserLaunchRequest?> takePendingBrowserLaunchRequest() async =>
      null;
}

/// Handles Flutter lifecycle notifications for app-owned resources.
abstract interface class AppLifecycleCoordinator {
  Future<void> onLifecycleStateChanged(AppLifecycleState state);
}

final class NoAppLifecycleCoordinator implements AppLifecycleCoordinator {
  const NoAppLifecycleCoordinator();

  @override
  Future<void> onLifecycleStateChanged(AppLifecycleState state) async {}
}

abstract interface class StartupService {
  /// Returns true when storage has not yet been configured by the user.
  Future<bool> isFirstRun();

  /// Completes storage setup and backend startup in source-defined order.
  Future<void> completeOnboarding();
}

/// Persistence and host lifecycle operations consumed by the Dart profile rules.
abstract interface class ProfileRepository {
  Future<ProfileSnapshot> load();
  Future<void> create(ProfileId id, ProfileName name, {bool isActive = false});
  Future<void> rename(ProfileId id, ProfileName name);
  Future<void> persistActiveProfile(ProfileId id);

  Iterable<Future<ProfileSwitchBlockReason?> Function()>
  get profileSwitchChecks;
}

final class ProfileSnapshot {
  ProfileSnapshot({required Iterable<ProfileItem> items, this.active})
    : items = List.unmodifiable(items);

  final List<ProfileItem> items;
  final ProfileItem? active;
}
