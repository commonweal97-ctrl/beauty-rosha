import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
  });
  tearDown(ApiService.clearCache);

  test('checkApiAvailability: 200 -> true', () async {
    ApiService.client = MockClient((req) async => _json({'ok': true}));
    final ok = await ApiService.checkApiAvailability();
    expect(ok, isTrue);
  });

  test('checkApiAvailability: 500 -> false', () async {
    ApiService.client = MockClient(
      (req) async => _json({'success': false}, 500),
    );
    final ok = await ApiService.checkApiAvailability();
    expect(ok, isFalse);
  });

  test('checkApiAvailability: timeout -> false', () async {
    ApiService.client = MockClient((req) async {
      await Future<void>.delayed(const Duration(seconds: 30));
      return _json({'ok': true});
    });
    final ok = await ApiService.checkApiAvailability();
    expect(ok, isFalse);
  }, timeout: const Timeout(Duration(seconds: 10)));

  test('listener: add + notify (200 -> true)', () async {
    final events = <bool>[];
    ApiService.addAvailabilityListener(({
      required bool isAvailable,
      required bool isBlocking,
    }) {
      events.add(isAvailable);
    });
    ApiService.client = MockClient((req) async => _json({'ok': true}));
    await ApiService.checkApiAvailability();
    expect(events, [true]);
  });

  test('listener: remove -> no notify', () async {
    final events = <bool>[];
    void listener({required bool isAvailable, required bool isBlocking}) {
      events.add(isAvailable);
    }

    ApiService.addAvailabilityListener(listener);
    ApiService.removeAvailabilityListener(listener);
    ApiService.client = MockClient((req) async => _json({'ok': true}));
    await ApiService.checkApiAvailability();
    expect(events, isEmpty);
  });

  test('checkApiAvailability: network error -> false', () async {
    ApiService.client = MockClient((req) async {
      throw http.ClientException('network down');
    });
    final ok = await ApiService.checkApiAvailability();
    expect(ok, isFalse);
  });
}
