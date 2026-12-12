import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/services/feature_flag_service.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FeatureFlagService.reset();
  });
  tearDown(FeatureFlagService.reset);

  test('load: 200 -> флаги доступны через isEnabled', () async {
    FeatureFlagService.setClient(
      MockClient(
        (_) async => _json({
          'success': true,
          'flags': {'rum_enabled': true, 'new_checkout': false},
        }),
      ),
    );
    await FeatureFlagService.load();
    expect(FeatureFlagService.isEnabled('rum_enabled'), isTrue);
    expect(FeatureFlagService.isEnabled('new_checkout'), isFalse);
    expect(FeatureFlagService.isEnabled('unknown'), isFalse);
  });

  test('load: 500 -> fallback false, не бросает', () async {
    FeatureFlagService.setClient(
      MockClient((_) async => _json({'success': false}, 500)),
    );
    await FeatureFlagService.load();
    expect(FeatureFlagService.isEnabled('rum_enabled'), isFalse);
  });

  test('load: невалидный JSON -> fallback, не бросает', () async {
    FeatureFlagService.setClient(
      MockClient(
        (_) async => http.Response.bytes(utf8.encode('not-json{'), 200),
      ),
    );
    await FeatureFlagService.load();
    expect(FeatureFlagService.isEnabled('rum_enabled'), isFalse);
  });

  test('TTL: 2-й load в пределах 60с не идёт в сеть', () async {
    var calls = 0;
    FeatureFlagService.setClient(
      MockClient((_) async {
        calls++;
        return _json({
          'success': true,
          'flags': {'rum_enabled': true},
        });
      }),
    );
    await FeatureFlagService.load();
    await FeatureFlagService.load();
    expect(calls, 1, reason: 'TTL 60с — второй вызов кэширован');
  });

  test('isEnabledCached: из prefs (load не вызывался)', () async {
    SharedPreferences.setMockInitialValues({'ff:rum_enabled': true});
    final v = await FeatureFlagService.isEnabledCached('rum_enabled');
    expect(v, isTrue);
  });

  test('setBaseUrl: DI seam подменяет URL', () async {
    var uri = '';
    FeatureFlagService.setBaseUrl('https://test.local');
    FeatureFlagService.setClient(
      MockClient((req) async {
        uri = req.url.toString();
        return _json({'success': true, 'flags': <String, dynamic>{}});
      }),
    );
    await FeatureFlagService.load();
    expect(uri, contains('test.local/api/features'));
  });
}
