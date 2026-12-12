// test/services/api_service_test.dart
import 'dart:async';
import 'dart:io';

import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('1. GET 200 + JSON -> success', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        expect(req.method, 'GET');
        expect(req.url.path, '/api/test/ok');
        return http.Response(
          '{"success":true,"data":{"x":1}}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final result = await ApiService.get('/api/test/ok', forceRefresh: true);
    expect(result.isSuccess, isTrue, reason: 'error=${result.errorOrNull}');
    // ignore: avoid_dynamic_calls — JSON response (dynamic by nature)
    expect(result.valueOrNull?['data']?['x'], 1);
    expect(calls, 1);
  });

  test('2. GET 401 -> failure', () async {
    ApiService.setClient(
      MockClient((req) async {
        return http.Response(
          '{"success":false,"message":"unauth"}',
          401,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final result = await ApiService.get('/api/test/unauth', forceRefresh: true);
    expect(result.isFailure, isTrue);
    expect(result.errorOrNull, isNotNull);
  });

  test('3. POST 500 (retry: false) -> failure, 1 call', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return http.Response('{"error":"boom"}', 500);
      }),
    );

    final result = await ApiService.post(
      '/api/test/fail',
      <String, dynamic>{},
      retry: false,
    );
    expect(result.isFailure, isTrue);
    expect(result.errorOrNull, isNotNull);
    expect(calls, 1, reason: 'retry=false -> exactly 1 call');
  });

  test('4. TimeoutException -> failure TimeoutError', () async {
    ApiService.setClient(
      MockClient((req) async {
        throw TimeoutException('t');
      }),
    );

    final result = await ApiService.get('/api/test/slow', forceRefresh: true);
    expect(result.isFailure, isTrue);
    expect(
      result.errorOrNull,
      isA<TimeoutError>(),
      reason: 'type=${result.errorOrNull.runtimeType}',
    );
  });

  test('5. SocketException -> failure NetworkError', () async {
    ApiService.setClient(
      MockClient((req) async {
        throw const SocketException('no network');
      }),
    );

    final result = await ApiService.get('/api/test/net', forceRefresh: true);
    expect(result.isFailure, isTrue);
    expect(
      result.errorOrNull,
      isA<NetworkError>(),
      reason: 'type=${result.errorOrNull.runtimeType}',
    );
  });

  test('6. POST body/headers reach client', () async {
    http.Request? captured;
    ApiService.setClient(
      MockClient((req) async {
        captured = req;
        return http.Response('{"ok":1}', 200);
      }),
    );

    final result = await ApiService.post('/api/test/echo', <String, dynamic>{
      'a': 1,
    }, retry: false);
    expect(result.isSuccess, isTrue);
    expect(captured, isNotNull);
    final req = captured;
    if (req == null) return;
    expect(req.method, 'POST');
    expect(req.url.path, '/api/test/echo');
    expect(req.body, '{"a":1}');
    expect(
      req.headers['Content-Type'] ?? req.headers['content-type'],
      contains('application/json'),
    );
  });
}
