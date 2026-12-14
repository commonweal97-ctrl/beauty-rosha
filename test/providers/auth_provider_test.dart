import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    ApiService.clearCache();
    await ApiService.clearSession();
  });

  test('isLoggedIn default false (гость)', () {
    final p = AuthProvider();
    expect(p.isLoggedIn, isFalse);
    expect(p.user.id, 0);
  });

  test('setLoggedIn(true) -> id/name/email, isLoggedIn=true', () {
    final p = AuthProvider();
    p.setLoggedIn(isLoggedIn: true, userId: 1, name: 'Ann', email: 'a@b.ru');
    expect(p.isLoggedIn, isTrue);
    expect(p.user.id, 1);
    expect(p.user.name, 'Ann');
    expect(p.user.email, 'a@b.ru');
  });

  test('setLoggedIn(false) -> гость (id=0)', () {
    final p = AuthProvider();
    p.setLoggedIn(isLoggedIn: true, userId: 1);
    expect(p.isLoggedIn, isTrue);
    p.setLoggedIn(isLoggedIn: false);
    expect(p.isLoggedIn, isFalse);
    expect(p.user.id, 0);
  });

  test('updateName -> user.name обновлён', () {
    final p = AuthProvider();
    p.setLoggedIn(isLoggedIn: true, userId: 1, name: 'Old');
    p.updateName('New');
    expect(p.user.name, 'New');
  });

  test('logout -> гость, prefs очищены, POST /api/auth/logout', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('userId', 1);
    await prefs.setString('userName', 'Ann');
    await prefs.setBool('isLoggedIn', true);

    var logoutCalled = false;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/auth/logout') {
          logoutCalled = true;
          return http.Response('{"success":true}', 200);
        }
        return http.Response('{"success":true,"data":{}}', 200);
      }),
    );

    final p = AuthProvider();
    p.setLoggedIn(isLoggedIn: true, userId: 1, name: 'Ann');
    await p.logout();

    expect(p.isLoggedIn, isFalse);
    expect(p.user.id, 0);
    expect(logoutCalled, isTrue);
    expect(prefs.getInt('userId'), isNull);
    expect(prefs.getString('userName'), isNull);
    // clearSession удаляет ключи полностью (не ставит false) — Ozon-way.
    expect(prefs.getBool('isLoggedIn'), isNull);
  });

  test('checkAuth: is_logged_in=true -> user из ответа, prefs', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/auth/check') {
          return http.Response(
            '{"success":true,"data":{"is_logged_in":true,"user_id":7,"user_name":"Bob","user_email":"b@b.ru"}}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{"success":true,"data":{}}', 200);
      }),
    );

    final p = AuthProvider();
    await p.checkAuth();

    expect(p.isLoggedIn, isTrue);
    expect(p.user.id, 7);
    expect(p.user.name, 'Bob');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('userId'), 7);
    expect(prefs.getBool('isLoggedIn'), isTrue);
  });

  test('checkAuth: is_logged_in=false -> гость', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/auth/check') {
          return http.Response(
            '{"success":true,"data":{"is_logged_in":false}}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{"success":true,"data":{}}', 200);
      }),
    );

    final p = AuthProvider();
    await p.checkAuth();
    expect(p.isLoggedIn, isFalse);
    expect(p.user.id, 0);
  });
}
