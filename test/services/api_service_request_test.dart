import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/services/api_service.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
  });
  tearDown(ApiService.clearCache);

  // ── 5xx → retry (maxAttempts=2, _maxRetries=1) ────────────
  test('GET 500 → ровно 2 попытки (retry 1 раз)', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((_) async {
        calls++;
        return _json({'success': false, 'message': 'boom'}, 500);
      }),
    );

    final r = await ApiService.get('/api/test/500');
    expect(r.isFailure, isTrue);
    expect(calls, 2, reason: '_maxRetries=1 → 2 попытки');
  });

  test('GET 500 → 500: retry не бесконечен, failure', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((_) async {
        calls++;
        // первый 500, второй 200
        return calls == 1
            ? _json({'success': false}, 500)
            : _json({
                'success': true,
                'data': {'ok': 1},
              });
      }),
    );

    final r = await ApiService.get('/api/test/500-200');
    expect(r.isSuccess, isTrue);
    expect(calls, 2);
  });

  // ── пустое тело → ServerError, без retry ─────────────────
  test('GET 200 + пустое тело → failure, 1 попытка', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((_) async {
        calls++;
        return http.Response.bytes(utf8.encode(''), 200);
      }),
    );

    final r = await ApiService.get('/api/test/empty');
    expect(r.isFailure, isTrue);
    expect(calls, 1, reason: 'пустое тело — не retryable');
  });

  // ── success:false в теле → failure ───────────────────────
  test('GET 200 + success:false → failure', () async {
    ApiService.setClient(
      MockClient((_) async => _json({'success': false, 'message': 'нет'})),
    );
    final r = await ApiService.get('/api/test/false');
    expect(r.isFailure, isTrue);
  });

  // ── 429 → rateLimitBackoff + retry (~1s) // slow ────────
  test('GET 429 → 2 попытки (rate-limit retry) // slow', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((_) async {
        calls++;
        return calls == 1
            ? _json({'success': false, 'message': 'rate'}, 429)
            : _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    final r = await ApiService.get('/api/test/429');
    expect(r.isSuccess, isTrue);
    expect(calls, 2);
  }, timeout: const Timeout(Duration(seconds: 10)));

  // ── кэш GET: 2-й вызов без запроса ──────────────────────
  test('GET кэширует: 2-й вызов не идёт в сеть', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((_) async {
        calls++;
        return _json({
          'success': true,
          'data': {'x': 1},
        });
      }),
    );

    await ApiService.get('/api/test/cache');
    await ApiService.get('/api/test/cache');
    expect(calls, 1, reason: '2-й GET из кэша (_cacheDuration=60s)');
  });

  // ── POST не кэшируется ──────────────────────────────────
  test('POST не кэшируется: 2 вызова = 2 запроса', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((_) async {
        calls++;
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    await ApiService.post('/api/test/post', {'a': 1});
    await ApiService.post('/api/test/post', {'a': 1});
    expect(calls, 2, reason: 'POST не кэшируется');
  });

  // ── queryParams: URL-энкод + фильтр null ─────────────────
  test('GET queryParams: null отбрасывается, значения URL-энкодятся', () async {
    var uri = '';
    ApiService.setClient(
      MockClient((req) async {
        uri = req.url.toString();
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    await ApiService.get(
      '/api/test/q',
      queryParams: {
        'a': 'x y',
        'b': null, // должен отбраться
        'c': 1,
      },
    );

    expect(uri, contains('a=x%20y'));
    expect(uri, contains('c=1'));
    expect(uri.contains('b='), isFalse, reason: 'null → отбрасывается');
  });

  // ── timeout → failure ───────────────────────────────────
  test('GET TimeoutException → failure (2 попытки)', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((_) async {
        calls++;
        throw http.ClientException('timeout');
      }),
    );

    final r = await ApiService.get('/api/test/timeout');
    expect(r.isFailure, isTrue);
    expect(calls, 2);
  });
}
