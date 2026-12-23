/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';

import 'package:anki_dart/profile_onboarding.dart';
import 'package:anki_dart/anki_dart.dart' show ReviewDeckExternalLaunch;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;

import 'app_config.dart';
import 'app_collection_callbacks.dart';
import 'app_services.dart';
import 'core_collection_flows.dart';
import 'android_home_widgets.dart';
import 'android_external_launch.dart';
import 'card_browser_screen.dart';
import 'deck_picker_screen.dart';
import 'l10n/app_localizations.dart';
import 'review_reminders_screen.dart';
import 'review_reminder_background.dart';
import 'global_preferences_screen.dart';
import 'study_preferences.dart';
import 'backup_policy.dart';
import 'deck_picker_repository.dart';
import 'web_backup_lifecycle.dart';
import 'collection_runtime_platform_stub.dart'
    if (dart.library.io) 'collection_runtime_platform_native.dart'
    if (dart.library.js_interop) 'collection_runtime_platform_web.dart'
    as collection_platform;

/// First-run setup, the active-profile home, and the shared profile manager.
final class StartupShell extends StatefulWidget {
  const StartupShell({
    required this.config,
    required this.services,
    this.onThemeModeChanged,
    this.onLocaleChanged,
    super.key,
  });

  final AppConfig config;
  final AppServices services;
  final ValueChanged<ThemeMode>? onThemeModeChanged;
  final ValueChanged<Locale?>? onLocaleChanged;

  @override
  State<StartupShell> createState() => _StartupShellState();
}

final class _StartupShellState extends State<StartupShell>
    with RestorationMixin, WidgetsBindingObserver {
  bool _loading = true;
  bool _firstRun = false;
  bool _deckPickerReviewerActive = false;
  String? _error;
  ProfileSnapshot? _snapshot;
  final RestorableString _routeStack = RestorableString('home');
  final RestorableString _browserLaunchDeckId = RestorableString('');
  final RestorableString _browserLaunchRequest = RestorableString('');
  final RestorableString _reminderDeckId = RestorableString('');
  ReviewDeckExternalLaunch? _earlyShortcut;
  (String, int)? _frameLaunch;
  final RestorableStringN _shortcutOwner = RestorableStringN(null);
  final RestorableString _shortcutReviewDeckId = RestorableString('');
  final RestorableInt _shortcutReviewLaunchGeneration = RestorableInt(0);
  final RestorableInt _widgetAddNoteGeneration = RestorableInt(0);
  final RestorableString _widgetDeckOptionsId = RestorableString('');
  final RestorableInt _widgetDeckOptionsGeneration = RestorableInt(0);
  final RestorableString _pendingReminderTap = RestorableString('');
  final RestorableString _queuedReminderTaps = RestorableString('[]');
  final RestorableBool _hasPendingReminderTap = RestorableBool(false);
  final RestorableBool _routeRequestSourceChecked = RestorableBool(false);
  final Set<String> _seenReminderTaps = {};
  final AndroidHomeWidgetHost _androidHomeWidgetHost = AndroidHomeWidgetHost();
  AndroidHomeWidgetLaunch? _deferredHomeWidgetLaunch;
  final Map<String, DateTime> _recentReminderTapDeliveries = {};
  bool _processingReminderTap = false;
  Future<void> _lifecycleQueue = Future<void>.value();
  bool _lifecycleDisposed = false;

  static const _homeRoute = 'home';
  static const _profilesRoute = 'profiles';
  static const _decksRoute = 'decks';
  static const _browserRoute = 'browser';
  static const _remindersRoute = 'reminders';
  static const _preferencesRoute = 'preferences';
  static const _duplicateReminderTapWindow = Duration(seconds: 5);

  List<String> get _routes => _routeStack.value.split(',');
  bool get _showProfiles => _routes.last == _profilesRoute;
  bool get _showDeckPicker => _routes.last == _decksRoute;
  bool get _showCardBrowser => _routes.last == _browserRoute;
  bool get _showReminders => _routes.last == _remindersRoute;
  bool get _showPreferences => _routes.last == _preferencesRoute;
  Int64? get _restoredBrowserLaunchDeckId {
    final value = _browserLaunchDeckId.value;
    return value.isEmpty ? null : Int64.parseInt(value);
  }

  AppBrowserLaunchRequest? get _restoredBrowserLaunchRequest {
    final value = _browserLaunchRequest.value;
    return value.isEmpty ? null : AppBrowserLaunchRequest.tryDeserialize(value);
  }

  @override
  String get restorationId => 'startup-shell';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_routeStack, 'route-stack');
    registerForRestoration(_browserLaunchDeckId, 'browser-launch-deck-id');
    registerForRestoration(_browserLaunchRequest, 'browser-launch-request');
    registerForRestoration(_reminderDeckId, 'reminder-deck-id');
    registerForRestoration(_shortcutOwner, 'shortcut-review-profile');
    registerForRestoration(_shortcutReviewDeckId, 'shortcut-review-deck-id');
    registerForRestoration(
      _shortcutReviewLaunchGeneration,
      'shortcut-review-launch-generation',
    );
    registerForRestoration(
      _widgetAddNoteGeneration,
      'android-widget-add-note-generation',
    );
    registerForRestoration(
      _widgetDeckOptionsId,
      'android-widget-deck-options-id',
    );
    registerForRestoration(
      _widgetDeckOptionsGeneration,
      'android-widget-deck-options-generation',
    );
    registerForRestoration(_pendingReminderTap, 'pending-reminder-tap');
    registerForRestoration(_queuedReminderTaps, 'queued-reminder-taps');
    registerForRestoration(_hasPendingReminderTap, 'has-pending-reminder-tap');
    registerForRestoration(
      _routeRequestSourceChecked,
      'route-request-source-checked',
    );
    final queuedTaps = _decodeQueuedReminderTaps();
    if (!_hasPendingReminderTap.value && queuedTaps.isNotEmpty) {
      _pendingReminderTap.value = queuedTaps.removeAt(0);
      _hasPendingReminderTap.value = true;
      _queuedReminderTaps.value = jsonEncode(queuedTaps);
    }
    final validRoutes = _routes.where(
      (route) => const {
        _homeRoute,
        _profilesRoute,
        _decksRoute,
        _browserRoute,
        _remindersRoute,
        _preferencesRoute,
      }.contains(route),
    );
    _setRoutes([
      _homeRoute,
      ...validRoutes.where((route) => route != _homeRoute),
    ]);
  }

  void _pushRoute(String route) {
    // The browser has one restorable launch state. Keep a single stack entry.
    if (route == _browserRoute) _editedSearch = null;
    final stack = <String>[];
    for (final prior in _routes) {
      if (route == _browserRoute && prior == route) continue;
      if (stack.lastOrNull != prior) stack.add(prior);
    }
    if (stack.lastOrNull != route) stack.add(route);
    _setRoutes(stack);
  }

  void _popRoute() {
    if (_routes.length <= 1) return;
    _setRoutes(_routes.sublist(0, _routes.length - 1));
    if (!_routes.contains(_browserRoute)) {
      _browserLaunchDeckId.value = '';
      _browserLaunchRequest.value = '';
    }
  }

  void _setRoutes(List<String> routes) {
    _routeStack.value = routes.join(',');
  }

  final _external = AndroidExternalLaunchSource();
  IncomingShare? _incoming;
  int _externalEpoch = 0;
  String? _editedSearch;
  int _externalBrowserGeneration = 0;
  bool _switchingProfile = false;
  bool _takingExternal = false;
  bool _externalWaiting = false;

  Future<void> _takeExternal() async {
    if (_error != null || _switchingProfile || !_external.enabled || _loading || !mounted ||
        !widget.services.collectionRuntimeConfigured ||
        !widget.services.collections.isInitialized) {
      return;
    }
    if (_takingExternal) {
      _externalWaiting = true;
      return;
    }
    var acknowledge = true;
    _takingExternal = true;
    final epoch = _externalEpoch;
    final owner = _snapshot?.active?.id;
    try {
      final request = await _external.take();
      if (request == null) return;
      _externalWaiting = true;
      // Keep a request behind an active review or dialog, bound to its owner.
      while (mounted && epoch == _externalEpoch && owner != null &&
          _snapshot?.active?.id == owner && !_loading) {
        if (!mounted) return;
        if (!_deckPickerReviewerActive && ModalRoute.isCurrentOf(context) != false) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (_error != null || _loading) {
        acknowledge = false;
        return;
      }
      if (!mounted || epoch != _externalEpoch || owner == null ||
          _snapshot?.active?.id != owner || _loading) {
        return;
      }
      if (request is AppBrowserLaunchRequest) {
        setState(() {
          _editedSearch = null;
          _externalBrowserGeneration++;
          _browserLaunchRequest.value = request.serialize();
          _browserLaunchDeckId.value = '';
          if (!_showCardBrowser) _pushRoute(_browserRoute);
        });
        await WidgetsBinding.instance.endOfFrame;
      } else if (request is IncomingShare) {
        setState(() {
          final edited = _editedSearch;
          if (_showCardBrowser && edited != null) {
            _browserLaunchRequest.value = AppBrowserLaunchRequest.fromInput(
              searchQueryJs: edited,
              launchDeckId: _restoredBrowserLaunchRequest?.launchDeckId ??
                  _restoredBrowserLaunchDeckId,
            )?.serialize() ?? '';
          }
          _incoming = request;
          if (!_showDeckPicker) _pushRoute(_decksRoute);
        });
        await WidgetsBinding.instance.endOfFrame;
        if (identical(_incoming, request)) _incoming = null;
        if (request.started) {
          if (mounted) unawaited(_external.acknowledge());
          await request.done;
        } else if (mounted && epoch == _externalEpoch) {
          // A manual paste/drop can still own the picker after its dialog
          // closes. Leave this request at the native queue head and retry.
          acknowledge = false;
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
    } on FormatException {
      _externalWaiting = true;
      if (mounted && epoch == _externalEpoch) {
        _showError(AppLocalizations.of(context)!.incomingInvalid);
      }
    } on Object {
      if (mounted) _showError(AppLocalizations.of(context)!.incomingInvalid);
    } finally {
      if (mounted && acknowledge) unawaited(_external.acknowledge());
      _takingExternal = false;
      if (_externalWaiting && mounted) {
        _externalWaiting = false;
        unawaited(_takeExternal());
      }
    }
  }

  Future<void> _takePendingRouteRequestIfReady() async {
    final services = widget.services;
    if (!services.collectionRuntimeConfigured ||
        !services.collections.isInitialized) {
      return;
    }
    if (!_routeRequestSourceChecked.value) {
      _routeRequestSourceChecked.value = true;
      final AppBrowserLaunchRequest? request;
      try {
        request = await services.routeRequests
            .takePendingBrowserLaunchRequest();
      } on Object catch (error) {
        if (!mounted) return;
        _routeRequestSourceChecked.value = false;
        _showError(error.toString());
        await _takePendingShortcutReviewLaunchIfReady();
        return;
      }
      if (!mounted) return;
      if (request != null) {
        final launchRequest = request;
        setState(() {
          _browserLaunchRequest.value = launchRequest.serialize();
          _browserLaunchDeckId.value =
              launchRequest.launchDeckId?.toString() ?? '';
          if (!_showCardBrowser) _pushRoute(_browserRoute);
        });
      }
    }
    unawaited(_takeExternal());
    if (mounted) await _takePendingShortcutReviewLaunchIfReady();
  }

  Future<void> _takePendingShortcutReviewLaunchIfReady() async {
    if (!widget.services.collectionRuntimeConfigured ||
        !widget.services.collections.isInitialized) {
      return;
    }
    try {
      if (_snapshot?.active != null && _earlyShortcut != null) {
        _onShortcutReviewLaunch(_earlyShortcut!);
        _earlyShortcut = null;
      }
      final destination = await widget.services.deckShortcuts
          .takePendingReviewDeckLaunch();
      if (destination != null) _onShortcutReviewLaunch(destination);
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  void _onShortcutReviewLaunch(ReviewDeckExternalLaunch destination) {
    if (!mounted || destination.deckId == 0) return;
    if (_snapshot?.active == null) {
      _earlyShortcut = destination;
      return;
    }
    // Coalesce duplicate host deliveries only until the next frame.
    // An intentional later launch must still reset a visible answer.
    final event = (_snapshot!.active!.id.value.toString(), destination.deckId);
    if (_frameLaunch == event) return;
    _frameLaunch = event;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_frameLaunch == event) _frameLaunch = null;
    });
    if (!mounted) return;
    setState(() {
      _shortcutOwner.value = _snapshot?.active?.id.value;
      _shortcutReviewDeckId.value = destination.deckId.toString();
      _shortcutReviewLaunchGeneration.value++;
      if (!_showDeckPicker) _pushRoute(_decksRoute);
    });
  }

  Future<void> _takePendingHomeWidgetLaunchIfReady() async {
    if (!widget.services.collectionRuntimeConfigured ||
        !widget.services.collections.isInitialized) {
      return;
    }
    try {
      final launch =
          _deferredHomeWidgetLaunch ??
          await _androidHomeWidgetHost.takePendingLaunch();
      _deferredHomeWidgetLaunch = null;
      if (launch != null) await _handleHomeWidgetLaunch(launch);
    } on MissingPluginException {
      // Older builds do not expose the widget channel.
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  Future<void> _handleHomeWidgetLaunch(AndroidHomeWidgetLaunch launch) async {
    if (!widget.services.collectionRuntimeConfigured ||
        !widget.services.collections.isInitialized) {
      _deferredHomeWidgetLaunch = launch;
      return;
    }
    final ownerProfileId = launch.profileId;
    if (ownerProfileId != null &&
        ownerProfileId != _snapshot?.active?.id.value) {
      _showError(
        'This widget belongs to another profile. Reconfigure it for the active profile.',
      );
      return;
    }
    if (launch.action == 'add_note') {
      setState(() {
        _widgetAddNoteGeneration.value++;
        if (!_showDeckPicker) _pushRoute(_decksRoute);
      });
    } else if (launch.action == 'deck_picker') {
      setState(() {
        if (!_showDeckPicker) _pushRoute(_decksRoute);
      });
    } else if (launch.action == 'card_analysis' && launch.deckId != null) {
      _onShortcutReviewLaunch(ReviewDeckExternalLaunch(launch.deckId!));
    } else if (launch.action == 'deck_options' && launch.deckId != null) {
      setState(() {
        _widgetDeckOptionsId.value = launch.deckId.toString();
        _widgetDeckOptionsGeneration.value++;
        if (!_showDeckPicker) _pushRoute(_decksRoute);
      });
    }
    await _refreshAndroidHomeWidgets();
  }

  Future<void> _refreshAndroidHomeWidgets() async {
    try {
      await _androidHomeWidgetHost.refreshFromCore(
        widget.services,
        collectionAlreadyOpen: true,
      );
    } on MissingPluginException {
      // Older builds do not expose the Android widget channel.
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  Future<void> _takePendingReminderTapIfReady() async {
    if (!mounted || _loading) return;
    final String? payload;
    try {
      payload = await widget.services.reminderTaps.takePendingReminderTap();
    } on Object catch (error) {
      if (!mounted) return;
      setState(
        () =>
            _error = AppLocalizations.of(context)!
                .reminderTapReadFailed(error.toString()),
      );
      return;
    }
    if (payload != null) {
      _onReminderTap(payload);
    } else if (_hasPendingReminderTap.value) {
      await _processPendingReminderTap();
    }
  }

  void _onReminderTap(String? payload) {
    if (!mounted) return;
    final value = payload ?? '';
    final now = DateTime.now();
    _recentReminderTapDeliveries.removeWhere(
      (_, deliveredAt) =>
          now.difference(deliveredAt) > _duplicateReminderTapWindow,
    );
    final previousDelivery = _recentReminderTapDeliveries[value];
    if (previousDelivery != null &&
        now.difference(previousDelivery) <= _duplicateReminderTapWindow) {
      return;
    }
    _recentReminderTapDeliveries[value] = now;
    if (!_seenReminderTaps.add(value)) return;
    if (_hasPendingReminderTap.value) {
      if (_pendingReminderTap.value != value) {
        final queued = _decodeQueuedReminderTaps();
        if (!queued.contains(value)) {
          queued.add(value);
          _queuedReminderTaps.value = jsonEncode(queued);
        }
      }
    } else {
      _pendingReminderTap.value = value;
      _hasPendingReminderTap.value = true;
    }
    if (!_loading) _processPendingReminderTap();
  }

  List<String> _decodeQueuedReminderTaps() {
    try {
      final decoded = jsonDecode(_queuedReminderTaps.value);
      if (decoded is List && decoded.every((item) => item is String)) {
        return decoded.cast<String>();
      }
    } on Object {
      // Corrupt restoration state must not block a newly delivered tap.
    }
    return [];
  }

  void _discardPendingReminderTap() {
    _seenReminderTaps.remove(_pendingReminderTap.value);
    final queued = _decodeQueuedReminderTaps();
    if (queued.isEmpty) {
      _pendingReminderTap.value = '';
      _hasPendingReminderTap.value = false;
      _queuedReminderTaps.value = '[]';
    } else {
      _pendingReminderTap.value = queued.removeAt(0);
      _hasPendingReminderTap.value = true;
      _queuedReminderTaps.value = jsonEncode(queued);
    }
  }

  Future<void> _processPendingReminderTap() async {
    if (!mounted ||
        _loading ||
        _processingReminderTap ||
        !_hasPendingReminderTap.value) {
      return;
    }
    final payload = _pendingReminderTap.value;
    final strings = AppLocalizations.of(context)!;
    if (payload.isEmpty) {
      _discardPendingReminderTap();
      _showError(strings.invalidReminderNotification);
      _processPendingReminderTap();
      return;
    }
    final parts = payload.split(':');
    final profileId = parts.length == 2 ? parts.first : '';
    final reminderId =
        parts.length == 2 && RegExp(r'^-?[0-9]+$').hasMatch(parts.last)
        ? int.tryParse(parts.last)
        : null;
    final validProfileId =
        profileId == 'default' ||
        RegExp(r'^p_[0-9a-f]{8}$').hasMatch(profileId);
    if (!validProfileId ||
        reminderId == null ||
        reminderId < -2147483648 ||
        reminderId > 2147483647) {
      _discardPendingReminderTap();
      _showError(strings.invalidReminderNotification);
      _processPendingReminderTap();
      return;
    }

    var switching = false;
    _processingReminderTap = true;
    try {
      var snapshot = await widget.services.profileManager.load();
      final target = snapshot.items
          .where((profile) => profile.id.value == profileId)
          .firstOrNull;
      if (target == null) {
        _discardPendingReminderTap();
        _showError(strings.reminderProfileUnavailable);
        return;
      }
      if (snapshot.active?.id != target.id) {
        if (_switchingProfile) return;
        switching = true;
        _beginProfileSwitch();
        final switchResult = await widget.services.profileManager
            .switchActiveProfile(target.id);
        if (!mounted) return;
        if (switchResult is ProfileSwitchGuardBlocked) {
          setState(
            () => _error = AppLocalizations.of(context)!.profileSwitchBlocked,
          );
          return;
        }
        snapshot = await widget.services.profileManager.load();
        if (snapshot.active?.id != target.id) {
          throw StateError('The requested profile did not become active.');
        }
      }
      final reminderFailure = await _reconcileProfileReminders(snapshot);
      await _openActiveCollection(snapshot);
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        _error = null;
        _discardPendingReminderTap();
        _setRoutes([_homeRoute, _decksRoute]);
      });
      if (reminderFailure != null) {
        _showError(
          strings.reminderProfileOpenedRestoreFailed(
            reminderFailure.toString(),
          ),
        );
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(
        () => _error = strings.reminderProfileOpenFailed(error.toString()),
      );
    } finally {
      if (switching) _endProfileSwitch();
      _processingReminderTap = false;
      if (mounted &&
          !_loading &&
          _hasPendingReminderTap.value &&
          _pendingReminderTap.value != payload) {
        _processPendingReminderTap();
      }
    }
  }

  Timer? _reminderTimer;
  bool _checking = false;
  String? _reconciledZone;
  Future<void> _checkReminders() async {
    if (!mounted ||
        _checking ||
        _lifecycleDisposed ||
        !{
          AppLifecycleState.resumed,
          AppLifecycleState.inactive,
        }.contains(WidgetsBinding.instance.lifecycleState) ||
        widget.services.reviewReminders == null) {
      return;
    }
    _checking = true;
    try {
      final zone = await widget.services.reviewReminders!.refreshZone();
      if (zone != null && zone != _reconciledZone && mounted) {
        final snapshot = await widget.services.profiles.load();
        if (mounted &&
            snapshot.active != null &&
            widget.services.collections.isOpenFor(snapshot.active!.id)) {
          await _reconcileProfileReminders(snapshot);
        }
      }
      if (mounted) await checkOpenReminders(widget.services);
    } catch (_) {
      /* Retry when the collection becomes available. */
    } finally {
      _checking = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _external.listen(() => unawaited(_takeExternal()));
    if (widget.services.reviewReminders != null) {
      _reminderTimer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => _checkReminders(),
      );
    }
    _androidHomeWidgetHost.setOnLaunch((launch) {
      unawaited(_handleHomeWidgetLaunch(launch));
    });
    _androidHomeWidgetHost.setRefreshHandler(() async {
      if (!widget.services.collectionRuntimeConfigured ||
          !widget.services.collections.isInitialized) {
        return const {'status': 'refresh-needed', 'reason': 'core-not-open'};
      }
      return loadAndroidHomeWidgetSnapshot(
        widget.services,
        collectionAlreadyOpen: true,
      );
    });
    widget.services.reminderTaps.setOnReminderTap(_onReminderTap);
    widget.services.deckShortcuts.setOnReviewDeckLaunch(
      _onShortcutReviewLaunch,
    );
    _initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_lifecycleDisposed) return;
    final delivery = _lifecycleQueue.then((_) async {
      if (!mounted || _lifecycleDisposed) return;
      await widget.services.lifecycleCoordinator.onLifecycleStateChanged(state);
      if (state == AppLifecycleState.resumed &&
          widget.services.collections.isInitialized) {
        unawaited(_checkReminders());
        await _takePendingHomeWidgetLaunchIfReady();
        await _refreshAndroidHomeWidgets();
      }
    });
    _lifecycleQueue = delivery.catchError((Object error, StackTrace _) {
      if (mounted && !_lifecycleDisposed) _showError(error.toString());
    });
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    _lifecycleDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _external.listen(null);
    _androidHomeWidgetHost.dispose();
    widget.services.reminderTaps.setOnReminderTap(null);
    widget.services.deckShortcuts.setOnReviewDeckLaunch(null);
    super.dispose();
  }

  Future<void> _initialize() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    late final bool firstRun;
    try {
      firstRun = await widget.services.startup.isFirstRun();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _collectionOpenError(
          error,
          fallback: AppLocalizations.of(context)!.startupCheckFailed,
        );
        _loading = false;
      });
      return;
    }

    Object? reminderFailure;
    if (!firstRun) {
      try {
        _snapshot = await widget.services.profileManager
            .initializeActiveProfile();
      } on Object catch (error) {
        if (!mounted) return;
        setState(() {
          _error = _collectionOpenError(
            error,
            fallback: AppLocalizations.of(context)!.profileLoadFailed,
          );
          _loading = false;
        });
        return;
      }
      reminderFailure = await _reconcileProfileReminders(_snapshot!);
      try {
        await _openActiveCollection(_snapshot!);
      } on Object catch (error) {
        if (!mounted) return;
        setState(() {
          _error = _collectionOpenError(error);
          _loading = false;
        });
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _firstRun = firstRun;
      _loading = false;
    });
    if (reminderFailure != null) {
      _showError(
        AppLocalizations.of(context)!
            .profileLoadedReminderRestoreFailed(reminderFailure.toString()),
      );
    }
    if (!firstRun) unawaited(_checkReminders());
    await _takePendingRouteRequestIfReady();
    await _takePendingReminderTapIfReady();
    await _takePendingHomeWidgetLaunchIfReady();
    await _refreshAndroidHomeWidgets();
  }

  Future<void> _completeOnboarding() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.services.startup.completeOnboarding();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _collectionOpenError(
          error,
          fallback: AppLocalizations.of(context)!.storageSetupFailed,
        );
        _loading = false;
      });
      return;
    }
    if (!mounted) return;
    setState(() => _firstRun = false);

    late final ProfileSnapshot snapshot;
    try {
      snapshot = await widget.services.profileManager.initializeActiveProfile();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _collectionOpenError(
          error,
          fallback: AppLocalizations.of(context)!.profileLoadFailed,
        );
        _loading = false;
      });
      return;
    }
    final reminderFailure = await _reconcileProfileReminders(snapshot);
    try {
      await _openActiveCollection(snapshot);
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        _loading = false;
      });
      if (reminderFailure != null) {
        _showError(
          AppLocalizations.of(context)!
              .profileLoadedReminderRestoreFailed(reminderFailure.toString()),
        );
      }
      unawaited(_checkReminders());
      await _takePendingRouteRequestIfReady();
      await _takePendingReminderTapIfReady();
      await _takePendingHomeWidgetLaunchIfReady();
      await _refreshAndroidHomeWidgets();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _collectionOpenError(error);
        _loading = false;
      });
    }
  }

  String _collectionOpenError(Object error, {String? fallback}) {
    final strings = AppLocalizations.of(context)!;
    if (error case WebProfileLockSupportError(:final issue)) {
      return switch (issue) {
        WebProfileLockSupportIssue.insecureOrigin =>
          strings.webProfileSecureOriginRequired,
        WebProfileLockSupportIssue.locksUnavailable =>
          strings.webProfileLocksUnavailable,
      };
    }
    if (error is WebProfileAlreadyOpenError) {
      return strings.webProfileAlreadyOpen;
    }
    if (error is WebSelectedCollectionUnavailable) {
      return '${strings.collectionOpenFailed}\n\n${strings.packageRecovery}';
    }
    return fallback ?? strings.collectionOpenFailed;
  }

  Future<void> _refreshProfiles() async {
    final snapshot = await widget.services.profileManager.load();
    if (snapshot.active == null) {
      throw StateError('Profile load returned no active profile.');
    }
    if (mounted) setState(() => _snapshot = snapshot);
  }

  Future<Object?> _reconcileProfileReminders(ProfileSnapshot snapshot) async {
    final service = widget.services.reviewReminders;
    final activeProfile = snapshot.active?.id;
    if (service == null || activeProfile == null) return null;
    try {
      String? zone;
      try {
        zone = await service.refreshZone();
      } on Object {
        // A missing zone must not prevent cancellation for an old profile.
        // Keep the marker unset so the next foreground check retries.
      }
      await service.reconcileProfileChange(
        previousProfile: null,
        activeProfile: activeProfile,
      );
      _reconciledZone = zone;
      return null;
    } on Object catch (error) {
      return error;
    }
  }

  Future<void> _openActiveCollection(ProfileSnapshot snapshot) async {
    if (!widget.services.collectionRuntimeConfigured) return;
    final active = snapshot.active;
    if (active == null) {
      throw StateError('Profile load returned no active profile.');
    }
    if (widget.services.collections.coreOwnsCollection) {
      await widget.services.collections.openCore(active.id);
      await _createCoreBackup();
      return;
    }
    final strings = AppLocalizations.of(context)!;
    await widget.services.collections.openOrCreate(
      active.id,
      callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
    );
    // Web snapshots run on collection open, not on a background timer.
    // Existing profiles opt in explicitly. Never infer that untagged backups
    // are disposable automatic snapshots.
    try {
      final runtime = widget.services.collections;
      final hours = runtime.storage?.readCollectionConfig(autoBackupHoursKey);
      if (hours is int && hours > 0 && hours <= 8760) {
        final flows = collection_platform.createWebBackupHistoryFlows(
          runtime,
          active.id,
          (storage) => appCollectionOpenCallbacks(storage, strings),
        );
        if (flows != null) {
          final history = await flows.listBackupHistory();
          if (snapshotDue(
            history
                .where((h) => isAutomaticSnapshot(h.path))
                .map((h) => h.modified),
            DateTime.now(),
            hours,
          )) {
            await flows.createBackup();
          }
        }
      }
    } on Object {
      if (mounted) _showError(strings.automaticBackupFailed(strings.tryAgain));
    }
  }

  Future<void> _createCoreBackup() async {
    try {
      await CoreCollectionFlows(widget.services.collections).createBackup();
    } on Object {
      if (mounted) {
        final strings = AppLocalizations.of(context)!;
        _showError(strings.automaticBackupFailed(strings.tryAgain));
      }
    }
  }

  void _showProfileLoadError() {
    if (!mounted) return;
    setState(() => _error = AppLocalizations.of(context)!.profileLoadFailed);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: _routes.length == 1,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !_deckPickerReviewerActive) setState(_popRoute);
      },
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null && _firstRun) {
      return _onboarding(strings);
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _initialize,
                child: Text(strings.tryAgain),
              ),
            ],
          ),
        ),
      );
    }
    if (_firstRun) return _onboarding(strings);

    final snapshot = _snapshot;
    if (snapshot == null) return const SizedBox.shrink();
    final active = snapshot.active;
    if (active == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.profileLoadFailed),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _initialize,
                child: Text(strings.tryAgain),
              ),
            ],
          ),
        ),
      );
    }
    if (_showProfiles) {
      return _profileManager(snapshot, strings);
    }
    if (_showCardBrowser) {
      return CardBrowserScreen(
        key: ValueKey(_externalBrowserGeneration),
        onSearchEdited: (value) => _editedSearch = value,
        controller: widget.services.cardBrowser,
        launchDeckId:
            _restoredBrowserLaunchRequest?.launchDeckId ??
            _restoredBrowserLaunchDeckId,
        launchOption: _restoredBrowserLaunchRequest?.option,
        onClose: () => setState(_popRoute),
      );
    }
    if (_showReminders) {
      final active = _snapshot?.active;
      final service = widget.services.reviewReminders;
      final deckId = BigInt.tryParse(_reminderDeckId.value);
      if (active == null || service == null || deckId == null) {
        return Scaffold(
          appBar: AppBar(title: Text(strings.reviewRemindersTitle)),
          body: Center(
            child: Text(
              service == null
                  ? strings.reminderStorageNotConfigured
                  : strings.reminderDestinationInvalid,
            ),
          ),
        );
      }
      return ReviewRemindersScreen(
        profileId: active.id,
        deckId: deckId,
        service: service,
        onClose: () => setState(_popRoute),
      );
    }
    if (_showPreferences) {
      return GlobalPreferencesScreen(
        key: ObjectKey(widget.services.collections.coreBackend ?? widget.services.collections.storage),
        onClose: () => setState(_popRoute),
        onThemeModeChanged: widget.onThemeModeChanged,
        onLocaleChanged: widget.onLocaleChanged,
        studyPreferences: StudyPreferences(widget.services.collections),
        backupFlows: widget.services.collections.coreOwnsCollection
            ? CoreCollectionFlows(widget.services.collections)
            : _snapshot?.active == null
            ? null
            : collection_platform.createWebBackupHistoryFlows(
                widget.services.collections,
                _snapshot!.active!.id,
                (storage) => appCollectionOpenCallbacks(
                  storage,
                  AppLocalizations.of(context)!,
                ),
              ),
        onBackupRestoreCompleted: () async {
          try {
            final picker = widget.services.deckPicker;
            if (picker is CollectionDeckPickerRepository) {
              await picker.invalidateUndoAfterCollectionRestore();
            }
          } finally {
            // Web restores reopen SQLite. Recreate the owner-bound settings
            // and backup actions even when there is no native undo history.
            if (mounted) setState(() {});
          }
        },
      );
    }
    if (_showDeckPicker) {
      return DeckPickerScreen(
        repository: widget.services.deckPicker,
        canReopenCommittedImport: () =>
            mounted && _showDeckPicker && !_switchingProfile,
        incomingShare: _incoming,
        profileId: _snapshot?.active?.id.toString(),
        shortcutHost: widget.services.deckShortcuts,
        initialReviewDeckId: _shortcutOwner.value == _snapshot?.active?.id.value
            ? int.tryParse(_shortcutReviewDeckId.value)
            : null,
        addNoteGeneration: _widgetAddNoteGeneration.value,
        initialDeckOptionsId: _widgetDeckOptionsId.value.isEmpty
            ? null
            : _widgetDeckOptionsId.value,
        deckOptionsLaunchGeneration: _widgetDeckOptionsGeneration.value,
        reviewLaunchGeneration: _shortcutReviewLaunchGeneration.value,
        exportDelivery: widget.services.exportDelivery,
        cardInfoLoader:
            widget.services.cardBrowser is CardBrowserCardInfoController
            ? (cardId) =>
                  (widget.services.cardBrowser as CardBrowserCardInfoController)
                      .loadCardInfo(cardId)
            : null,
        onClose: () => setState(_popRoute),
        onBrowseCards: (deckId) => setState(() {
          _browserLaunchRequest.value = '';
          _browserLaunchDeckId.value = deckId.toString();
          _pushRoute(_browserRoute);
        }),
        onStatisticsSearch: (query) {
          final request = AppBrowserLaunchRequest.fromInput(
            searchQueryJs: query,
            allDecks: true,
          );
          if (request == null) return;
          setState(() {
            _browserLaunchDeckId.value = '';
            _browserLaunchRequest.value = request.serialize();
            _pushRoute(_browserRoute);
          });
        },
        onScheduleReminders: (deckId) => setState(() {
          _reminderDeckId.value = deckId.toString();
          _pushRoute(_remindersRoute);
        }),
        onOpenPreferences: () => setState(() => _pushRoute(_preferencesRoute)),
        onDeckDataChanged: _refreshAndroidHomeWidgets,
        onReviewerRouteChanged: (active) {
          if (!mounted) return;
          setState(() {
            _deckPickerReviewerActive = active;
            if (!active) _shortcutReviewDeckId.value = '';
          });
        },
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.config.appName)),
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.activeProfile(active.name)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => setState(() => _pushRoute(_decksRoute)),
                    icon: const Icon(Icons.style),
                    label: Text(strings.openDecks),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () => setState(() => _pushRoute(_profilesRoute)),
                    icon: const Icon(Icons.switch_account),
                    label: Text(strings.profiles),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _onboarding(AppLocalizations strings) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.style, size: 52),
                    const SizedBox(height: 20),
                    Text(
                      strings.welcomeTitle,
                      style: Theme.of(context).textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(strings.welcomeBody, textAlign: TextAlign.center),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _completeOnboarding,
                      child: Text(
                        _error == null ? strings.setupAnki : strings.tryAgain,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _profileManager(ProfileSnapshot snapshot, AppLocalizations strings) =>
      Scaffold(
        appBar: AppBar(
          title: Text(strings.switchProfileTitle),
          leading: IconButton(
            tooltip: strings.close,
            onPressed: () => setState(_popRoute),
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const Key('add-profile'),
          onPressed: () => _editName(),
          icon: const Icon(Icons.add),
          label: Text(strings.addProfile),
        ),
        body: ListView(
          children: [
            for (final profile in snapshot.items)
              ListTile(
                key: Key('select-${profile.id.value}'),
                leading: CircleAvatar(
                  child: Text(
                    profile.initial(firstGraphemeOrNull: _firstGrapheme),
                  ),
                ),
                title: Text(profile.name),
                selected: profile.id == snapshot.active?.id,
                onTap: () => _switchProfile(profile.id),
                trailing: IconButton(
                  key: Key('rename-${profile.id.value}'),
                  tooltip: strings.editProfile(profile.name),
                  onPressed: () => _editName(profile: profile),
                  icon: const Icon(Icons.edit),
                ),
              ),
          ],
        ),
      );

  Future<void> _switchProfile(ProfileId id) async {
    if (_switchingProfile) return;
    _beginProfileSwitch();
    try {
      await _switchProfileInner(id);
    } finally {
      _endProfileSwitch();
    }
  }

  void _beginProfileSwitch() {
    _editedSearch = null;
    _switchingProfile = true;
    unawaited(_external.clear());
    _browserLaunchDeckId.value = '';
    _browserLaunchRequest.value = '';
    _externalEpoch++;
    _incoming = null;
  }

  void _endProfileSwitch() {
    // The channel is FIFO. Enqueue the clear before any subsequent take.
    unawaited(_external.clear());
    _switchingProfile = false;
  }

  Future<void> _switchProfileInner(ProfileId id) async {
    final previousProfile = _snapshot?.active?.id;
    try {
      final result = await widget.services.profileManager.switchActiveProfile(
        id,
      );
      if (!mounted) return;
      if (result is ProfileSwitchGuardBlocked) {
        _showError(AppLocalizations.of(context)!.profileSwitchBlocked);
        return;
      }
    } on Object {
      if (mounted) {
        _showError(AppLocalizations.of(context)!.profileSwitchFailed);
      }
      return;
    }
    late final ProfileSnapshot snapshot;
    try {
      snapshot = await widget.services.profileManager.load();
      if (snapshot.active == null) {
        throw StateError('Profile load returned no active profile.');
      }
    } on Object {
      _showProfileLoadError();
      return;
    }
    Object? reminderFailure;
    final reminderService = widget.services.reviewReminders;
    if (reminderService != null && snapshot.active != null) {
      try {
        // The active profile is persisted before opening its collection. Keep
        // OS alarms aligned even if collection setup fails after that switch.
        await reminderService.reconcileProfileChange(
          previousProfile: previousProfile,
          activeProfile: snapshot.active!.id,
        );
      } on Object catch (error) {
        reminderFailure = error;
      }
    }
    try {
      await _openActiveCollection(snapshot);
    } on Object {
      if (!mounted) return;
      setState(() {
        _error = reminderFailure == null
            ? AppLocalizations.of(context)!.collectionOpenFailed
            : AppLocalizations.of(context)!
                  .collectionOpenReminderReconcileFailed(
                    AppLocalizations.of(context)!.collectionOpenFailed,
                    reminderFailure.toString(),
                  );
        _loading = false;
      });
      return;
    }
    if (mounted) {
      setState(() => _snapshot = snapshot);
      if (reminderFailure != null) {
        _showError(
          AppLocalizations.of(
            context,
          )!.profileChangedReminderReconcileFailed(reminderFailure.toString()),
        );
      }
    }
    await _refreshAndroidHomeWidgets();
  }

  Future<void> _editName({ProfileItem? profile}) async {
    final strings = AppLocalizations.of(context)!;
    final result = await showDialog<ProfileName>(
      context: context,
      builder: (_) => _ProfileNameDialog(
        initialName: profile?.name,
        title: profile == null ? strings.addProfile : strings.rename,
        submitLabel: profile == null ? strings.add : strings.save,
      ),
    );
    if (result == null || !mounted) return;
    try {
      if (profile == null) {
        await widget.services.profileManager.createNewProfile(result);
      } else {
        await widget.services.profileManager.renameProfile(profile.id, result);
      }
    } on Object {
      if (mounted) _showError(strings.profileOperationFailed);
      return;
    }
    try {
      await _refreshProfiles();
    } on Object {
      _showProfileLoadError();
    }
  }
}

final class _ProfileNameDialog extends StatefulWidget {
  const _ProfileNameDialog({
    required this.title,
    required this.submitLabel,
    this.initialName,
  });

  final String title;
  final String submitLabel;
  final String? initialName;

  @override
  State<_ProfileNameDialog> createState() => _ProfileNameDialogState();
}

final class _ProfileNameDialogState extends State<_ProfileNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName ?? '',
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(AppLocalizations strings) {
    final validation = ProfileName.validate(_controller.text);
    if (validation is ProfileNameEmpty) {
      setState(() => _error = strings.profileNameEmptyError);
    } else if (validation is ProfileNameTooLong) {
      setState(
        () => _error = strings.profileNameTooLongError(ProfileName.maxLength),
      );
    } else {
      Navigator.of(context).pop((validation as ProfileNameValid).name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('profile-name'),
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(strings),
        decoration: InputDecoration(
          labelText: strings.profileName,
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => _submit(strings),
          child: Text(widget.submitLabel),
        ),
      ],
    );
  }
}

String? _firstGrapheme(String value) =>
    value.isEmpty ? null : value.characters.first;
