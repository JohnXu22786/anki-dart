// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_app/android_external_launch.dart';
import 'package:anki_app/app_contracts.dart';
import 'package:anki_dart/anki_dart.dart' show BrowserLaunchDeepLink;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const base = 'anki://x-callback-url/browser?search=';
  test('browser deep links only accept a single search', () {
    final request =
        parseExternalLaunch({'url': '${base}dog'}) as AppBrowserLaunchRequest;
    expect(request.option, const BrowserLaunchDeepLink('dog'));
    for (final url in [
      'https://example.org',
      'file:///a.csv',
      base,
      '${base}dog&profileId=other',
      '${base}dog#fragment',
      '$base%00',
      '$base%',
      '$base${'x' * 8193}',
    ]) {
      expect(parseExternalLaunch({'url': url}), isNull);
    }
  });

  test('shared URLs stay text and only bounded documents reach preview', () {
    final share = parseExternalLaunch({'text': '${base}dog'}) as IncomingShare;
    expect(share.text, '${base}dog');
    final data = Uint8List.fromList([1, 2]);
    final file = parseExternalLaunch({
      'name': 'shared.csv',
      'bytes': data,
    }) as IncomingShare;
    expect(file.file!.size, 2);
    expect(
      parseExternalLaunch({'name': '../shared.csv', 'bytes': data}),
      isNull,
    );
    expect(
      parseExternalLaunch({'name': 'shared.csv', 'bytes': Uint8List(8388609)}),
      isNull,
    );
  });

  test('cold and subsequent Android requests are consumed once', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    const channel = MethodChannel('net.anki/external_launch');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Object? pending = {'url': '${base}dog'};
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'ackExternalLaunch') {
        if (call.arguments == 'head') pending = null;
        return null;
      }
      if (call.method != 'takePendingExternalLaunch') {
        throw MissingPluginException();
      }
      return pending == null ? null : {'id': 'head', 'payload': pending};
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    });
    final source = AndroidExternalLaunchSource();
    expect(await source.take(), isA<AppBrowserLaunchRequest>());
    expect(pending, isNotNull);
    await source.acknowledge();
    expect(await source.take(), isNull);
    pending = {
      'name': 'shared.csv',
      'bytes': Uint8List.fromList([97]),
    };
    expect(await source.take(), isA<IncomingShare>());
    expect(pending, isNotNull);
    await source.acknowledge();
    expect(await source.take(), isNull);
  });
}
