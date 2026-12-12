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
  tearDown(() => ApiService.clearCache());

  test('checkUser: POST /api/auth/check + body', () async {
    String? path;
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        path = req.url.path;
        body = jsonDecode(req.body) as Map<String, dynamic>;
        return _json({
          'success': true,
          'data': {'exists': true},
        });
      }),
    );

    final r = await ApiService.checkUser('+79990001122', 'phone');
    expect(r.isSuccess, isTrue);
    expect(path, '/api/auth/check');
    expect(body?['identifier'], '+79990001122');
    expect(body?['type'], 'phone');
  });

  test('checkUserExists: POST /api/auth/check-user + body', () async {
    String? path;
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        path = req.url.path;
        body = jsonDecode(req.body) as Map<String, dynamic>;
        return _json({
          'success': true,
          'data': {'exists': false},
        });
      }),
    );

    final r = await ApiService.checkUserExists('a@b.c', 'email');
    expect(r.isSuccess, isTrue);
    expect(path, '/api/auth/check-user');
    expect(body?['identifier'], 'a@b.c');
    expect(body?['type'], 'email');
  });

  test('sendOtp: POST /api/auth/send-otp (no email)', () async {
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        body = jsonDecode(req.body) as Map<String, dynamic>;
        return _json({'success': true});
      }),
    );

    final r = await ApiService.sendOtp(42);
    expect(r.isSuccess, isTrue);
    expect(body?['user_id'], 42);
    expect(body?.containsKey('email'), isFalse);
  });

  test('sendOtp: with email', () async {
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        body = jsonDecode(req.body) as Map<String, dynamic>;
        return _json({'success': true});
      }),
    );

    final r = await ApiService.sendOtp(42, email: 'a@b.c');
    expect(r.isSuccess, isTrue);
    expect(body?['user_id'], 42);
    expect(body?['email'], 'a@b.c');
  });

  test('sendOtp: empty email -> NOT in body', () async {
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        body = jsonDecode(req.body) as Map<String, dynamic>;
        return _json({'success': true});
      }),
    );

    final r = await ApiService.sendOtp(42, email: '');
    expect(r.isSuccess, isTrue);
    expect(body?.containsKey('email'), isFalse);
  });
}
