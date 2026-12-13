/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';

import 'package:anki_backend_protocol/anki/config.pb.dart' as config;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_app/core_collection_services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Core config JSON uses collection config service methods', () async {
    final requests = <(int, int, List<int>)>[];
    final services = CoreCollectionServices((
      serviceId,
      methodId,
      request,
    ) async {
      requests.add((serviceId, methodId, request));
      if (methodId == 4) {
        return generic.Json(json: utf8.encode('{"savedFilters":{"a":"query"}}'))
            .writeToBuffer();
      }
      return generic.Empty().writeToBuffer();
    });

    final loaded = await services.getAllConfig();
    await services.setConfigJsonNoUndo(
      'savedFilters',
      utf8.encode('{"a":"query"}'),
    );

    expect(utf8.decode(loaded.json), '{"savedFilters":{"a":"query"}}');
    expect(requests.map((request) => request.$2), [4, 2]);
    expect(generic.Empty.fromBuffer(requests.first.$3), isA<generic.Empty>());
    final written = config.SetConfigJsonRequest.fromBuffer(requests.last.$3);
    expect(written.key, 'savedFilters');
    expect(utf8.decode(written.valueJson), '{"a":"query"}');
  });
}
