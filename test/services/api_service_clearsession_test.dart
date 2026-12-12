import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
  });
  tearDown(() => ApiService.clearCache());

  test('clearSession: removes 9 auth keys from prefs', () async {
    SharedPreferences.setMockInitialValues({
      'saved_cookies': 'x',
      'remember_token': 'x',
      'isLoggedIn': true,
      'userId': 42,
      'userName': 'x',
      'userPhone': 'x',
      'userEmail': 'x',
      'fcm_token': 'x',
      'cached_qr_card': 'x',
      'keep_me': 'y',
    });

    await ApiService.clearSession();
    final prefs = await SharedPreferences.getInstance();

    expect(prefs.getString('saved_cookies'), isNull);
    expect(prefs.getString('remember_token'), isNull);
    expect(prefs.getBool('isLoggedIn'), isNull);
    expect(prefs.getInt('userId'), isNull);
    expect(prefs.getString('userName'), isNull);
    expect(prefs.getString('userPhone'), isNull);
    expect(prefs.getString('userEmail'), isNull);
    expect(prefs.getString('fcm_token'), isNull);
    expect(prefs.getString('cached_qr_card'), isNull);
    expect(
      prefs.getString('keep_me'),
      'y',
      reason: 'unrelated key not removed',
    );
  });

  test('clearSession: clears cache (GET after -> server hit)', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return http.Response.bytes(utf8.encode(jsonEncode({'ok': true})), 200);
      }),
    );

    await ApiService.get('/api/health');
    await ApiService.get('/api/health');
    expect(calls, 1, reason: 'cache hit on 2nd call');

    await ApiService.clearSession();
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return http.Response.bytes(utf8.encode(jsonEncode({'ok': true})), 200);
      }),
    );
    await ApiService.get('/api/health');
    expect(calls, 2, reason: 'after clearSession -> server hit');
  });
}
