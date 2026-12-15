import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/services/auth_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:beauty_rosha/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  // ── saveLogin / getSavedLogin ────────────────────────────
  test('saveLogin → getSavedLogin возвращает те же поля', () async {
    await AuthService.saveLogin(userId: 42, name: 'Иван', email: 'i@e.ru');
    final r = await AuthService.getSavedLogin();

    expect(r, isNotNull);
    expect(r!['userId'], 42);
    expect(r['userName'], 'Иван');
    expect(r['userEmail'], 'i@e.ru');
  });

  test('getSavedLogin: пусто → null', () async {
    final r = await AuthService.getSavedLogin();
    expect(r, isNull);
  });

  // ── isLoggedIn ───────────────────────────────────────────
  test('isLoggedIn: пусто → false', () async {
    expect(await AuthService.isLoggedIn(), isFalse);
  });

  test('isLoggedIn: после saveLogin → true', () async {
    await AuthService.saveLogin(userId: 1, name: 'A', email: 'a@a.ru');
    expect(await AuthService.isLoggedIn(), isTrue);
  });

  // ── remember_token ───────────────────────────────────────
  test('saveRememberToken → getRememberToken', () async {
    await AuthService.saveRememberToken('tok-123');
    expect(await AuthService.getRememberToken(), 'tok-123');
  });

  test('getRememberToken: пусто → null', () async {
    expect(await AuthService.getRememberToken(), isNull);
  });

  // ── clearLogin ───────────────────────────────────────────
  test('clearLogin: чистит логин И remember_token', () async {
    await AuthService.saveLogin(userId: 1, name: 'A', email: 'a@a.ru');
    await AuthService.saveRememberToken('tok-123');

    await AuthService.clearLogin();

    expect(await AuthService.isLoggedIn(), isFalse);
    expect(await AuthService.getSavedLogin(), isNull);
    expect(await AuthService.getRememberToken(), isNull);
  });

  // ── refreshToken ─────────────────────────────────────────
  test('refreshToken: успех -> новый токен сохранён', () async {
    ApiService.setClient(
      MockClient((req) async {
        return http.Response(
          jsonEncode({'success': true, 'remember_token': 'new-token-123'}),
          200,
        );
      }),
    );

    final t = await AuthService.refreshToken();
    expect(t, 'new-token-123');
    expect(await AuthService.getRememberToken(), 'new-token-123');
  });

  test('refreshToken: ошибка -> null, токен не меняется', () async {
    ApiService.setClient(
      MockClient((req) async {
        return http.Response(jsonEncode({'success': false}), 500);
      }),
    );

    final t = await AuthService.refreshToken();
    expect(t, isNull);
  });

  test('refreshToken: пустой ответ -> null', () async {
    ApiService.setClient(
      MockClient((req) async {
        return http.Response(jsonEncode({'success': true}), 200);
      }),
    );

    final t = await AuthService.refreshToken();
    expect(t, isNull);
  });

  // ── currentToken ─────────────────────────────────────────
  test('currentToken: prefs -> токен', () async {
    await AuthService.saveRememberToken('prefs-token');
    final t = await AuthService.currentToken();
    expect(t, 'prefs-token');
  });
}
