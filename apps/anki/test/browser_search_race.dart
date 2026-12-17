/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:async';
import 'dart:convert';

import 'package:anki_app/core_collection_services.dart';

import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_dart/anki_dart.dart'
    show BrowserColumnMode, BrowserSortNoOrdering, BrowserSearchHistoryEntry;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _DelayedColumnRead extends SharedPreferencesAsync {
  final modeRead = Completer<void>();
  final modeRelease = Completer<void>();
  final changingMode = Completer<void>();
  @override
  Future<bool?> getBool(String key) async {
    if (changingMode.isCompleted &&
        key == 'anki.browser.noSorting' &&
        !modeRead.isCompleted) {
      modeRead.complete();
      await modeRelease.future;
    }
    return super.getBool(key);
  }

  final sorting = Completer<void>();
  final save = Completer<void>();

  @override
  Future<void> setBool(String key, bool value) async {
    if (key == 'anki.browser.noSorting' && !sorting.isCompleted) {
      sorting.complete();
      await save.future;
    }
    await super.setBool(key, value);
  }

  final entered = Completer<void>();
  final release = Completer<void>();
  final delay = Completer<void>();

  @override
  Future<String?> getString(String key) async {
    if (delay.isCompleted && !entered.isCompleted && key == 'activeCols') {
      entered.complete();
      await release.future;
    }
    return super.getString(key);
  }
}

Future<void> checkOverlappingSearch(
  CollectionRuntime runtime,
  String query,
) async {
  final previous = SharedPreferencesAsyncPlatform.instance;
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final prefs = _DelayedColumnRead();
  try {
    Future<void> expectCoreMode(bool notes) async {
      if (!runtime.coreOwnsCollection) return;
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            runtime.coreBackend!.runServiceMethod(serviceId, methodId, request),
      );
      final config = jsonDecode(utf8.decode((await services.getAllConfig()).json));
      // IDs can coincide in a fresh collection and mask a mode mismatch.
      expect(config['browserTableShowNotesMode'] == true, notes);
    }

    final controller = CollectionCardBrowserController(
      runtime,
      preferences: prefs,
    );
    final loading = expectLater(controller.load(), throwsStateError);
    final initial = await controller.search(query);
    await loading;
    expect(initial.rows, hasLength(1));
    prefs.delay.complete();
    final older = controller.search('');
    await prefs.entered.future;
    final latest = await controller.updateMode(BrowserColumnMode.cards);
    final rejected = expectLater(older, throwsStateError);
    prefs.release.complete();
    await rejected;
    expect(latest.rows.length, greaterThan(1));
    expect(await controller.updateMode(BrowserColumnMode.cards), same(latest));
    final sorting = expectLater(
      controller.updateSort(const BrowserSortNoOrdering()),
      throwsStateError,
    );
    await prefs.sorting.future;
    final searching = runtime.coreOwnsCollection
        ? controller.refresh()
        : controller.selectBrowserDeck(
            await controller.loadSelectedBrowserDeck(),
          );
    prefs.save.complete();
    await sorting;
    final sorted = await searching;
    expect(sorted.sortType, isA<BrowserSortNoOrdering>());
    expect(sorted.rows.length, greaterThan(1));
    prefs.changingMode.complete();
    final changing = expectLater(
      controller.updateMode(BrowserColumnMode.notes),
      throwsStateError,
    );
    await prefs.modeRead.future;
    final pending = controller.search(query);
    prefs.modeRelease.complete();
    await changing;
    final result = await pending;
    expect(result.mode, BrowserColumnMode.notes);
    await expectCoreMode(true);
    expect(result.rows, hasLength(1));
    final back = expectLater(
      controller.updateMode(BrowserColumnMode.cards),
      throwsStateError,
    );
    final reordered = await controller.updateSort(
      const BrowserSortNoOrdering(),
    );
    await back;
    expect(reordered.mode, BrowserColumnMode.cards);
    await expectCoreMode(false);
    expect(reordered.sortType, isA<BrowserSortNoOrdering>());
    await controller.restoreSearchHistoryEntry(
      const BrowserSearchHistoryEntry(query: "nid:999"),
    );
    final restored = await controller.selectBrowserDeck(null);
    expect(restored.rows, isEmpty);
    final history = controller.restoreSearchHistoryEntry(
      const BrowserSearchHistoryEntry(query: 'nid:999'),
    );
    final current = controller.search(query);
    await history;
    expect((await current).rows, hasLength(1));
    expect((await controller.refresh()).rows, hasLength(1));
  } finally {
    if (!prefs.modeRelease.isCompleted) prefs.modeRelease.complete();
    if (!prefs.save.isCompleted) prefs.save.complete();
    if (!prefs.release.isCompleted) prefs.release.complete();
    SharedPreferencesAsyncPlatform.instance = previous;
  }
}
