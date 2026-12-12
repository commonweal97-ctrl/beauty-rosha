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

  // clearSession() трогает _client/health-check — сбрасываем между тестами
  setUp(() async {
    // 1) мок ДО clearSession — иначе getInstance() кинет MissingPluginException
    SharedPreferences.setMockInitialValues({});
    // 2) сброс static-кэша (_cookiesLoadingFuture, _cookies) + чистит prefs
    await ApiService.clearSession();
    // 3) кэш ответов
    ApiService.clearCache();
  });
  tearDown(() async {
    ApiService.stopHealthCheck();
    SharedPreferences.setMockInitialValues({});
  });

  // ── _doLoadCookies ───────────────────────────────────────
  test('loadCookies: пусто в prefs → cookies пустая строка', () async {
    await ApiService.loadCookies();
    expect(ApiService.cookies, '', reason: 'join на пустом map = ""');
  });

  test(
    'loadCookies: saved_cookies "a=1; b=2" → cookies содержит оба',
    () async {
      SharedPreferences.setMockInitialValues({'saved_cookies': 'a=1; b=2'});
      await ApiService.loadCookies();
      expect(ApiService.cookies, contains('a=1'));
      expect(ApiService.cookies, contains('b=2'));
    },
  );

  test('loadCookies: remember_token добавляется в cookies', () async {
    SharedPreferences.setMockInitialValues({'remember_token': 'tok-xyz'});
    await ApiService.loadCookies();
    expect(ApiService.cookies, contains('remember_token=tok-xyz'));
  });

  test('loadCookies: saved_cookies + remember_token → оба в cookies', () async {
    SharedPreferences.setMockInitialValues({
      'saved_cookies': 'a=1',
      'remember_token': 'tok-xyz',
    });
    await ApiService.loadCookies();
    expect(ApiService.cookies, contains('a=1'));
    expect(ApiService.cookies, contains('remember_token=tok-xyz'));
  });

  // ── setCookie ────────────────────────────────────────────
  test('setCookie: merge + persist (force) в prefs', () async {
    await ApiService.setCookie('csrf_token=abc');
    expect(ApiService.cookies, contains('csrf_token=abc'));

    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString('saved_cookies'),
      contains('csrf_token=abc'),
      reason: 'setCookie → _persistCookies(force:true)',
    );
  });

  test(
    'setCookie: value с "=" внутри (token=abc.def==) сохраняется целиком',
    () async {
      await ApiService.setCookie('jwt=abc.def==');
      expect(ApiService.cookies, contains('jwt=abc.def=='));
    },
  );

  test('setCookie: без "=" → no-op (parts.length < 2)', () async {
    await ApiService.setCookie('badcookie');
    expect(ApiService.cookies ?? '', isNot(contains('badcookie')));
  });

  // ── _saveCookies через _request (set-cookie header) ──────
  test('ответ с set-cookie → cookies обновлён (_saveCookies)', () async {
    ApiService.setClient(
      MockClient((_) async {
        return http.Response.bytes(
          utf8.encode(jsonEncode({'success': true, 'data': {}})),
          200,
          headers: {'set-cookie': 'session_id=s1; Path=/; HttpOnly'},
        );
      }),
    );

    await ApiService.get('/api/test/setcookie');
    expect(
      ApiService.cookies,
      contains('session_id=s1'),
      reason: '_saveCookies парсит set-cookie header',
    );
  });

  // ── clearSession ─────────────────────────────────────────
  test('clearSession: cookies=null + prefs очищены', () async {
    SharedPreferences.setMockInitialValues({
      'saved_cookies': 'a=1',
      'remember_token': 'tok',
      'isLoggedIn': 'true',
      'userId': '42',
      'userName': 'Иван',
      'userPhone': '+7',
      'userEmail': 'i@e.ru',
      'fcm_token': 'f',
      'cached_qr_card': 'qr',
    });
    await ApiService.loadCookies();
    expect(ApiService.cookies, isNotEmpty);

    await ApiService.clearSession();

    expect(ApiService.cookies, isNull, reason: 'clearSession → _cookies=null');
    final prefs = await SharedPreferences.getInstance();
    for (final k in const [
      'saved_cookies',
      'remember_token',
      'isLoggedIn',
      'userId',
      'userName',
      'userPhone',
      'userEmail',
      'fcm_token',
      'cached_qr_card',
    ]) {
      expect(prefs.getString(k), isNull, reason: 'prefs "$k" удалён');
    }
  });
}
