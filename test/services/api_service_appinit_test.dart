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

  test('appInit(forceRefresh: true): GET /api/app/init -> success', () async {
    String? path;
    ApiService.setClient(
      MockClient((req) async {
        path = req.url.path;
        return _json({
          'success': true,
          'data': {'categories': <dynamic>[]},
        });
      }),
    );

    final r = await ApiService.appInit(forceRefresh: true);
    expect(r.isSuccess, isTrue);
    expect(path, '/api/app/init');
  });

  test('appInit(forceRefresh: true): 500 -> failure', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': false, 'message': 'down'}, 500),
      ),
    );

    final r = await ApiService.appInit(forceRefresh: true);
    expect(r.isFailure, isTrue);
  });

  test('appInit(forceRefresh: true): network error -> failure', () async {
    ApiService.setClient(
      MockClient((req) async {
        throw http.ClientException('network down');
      }),
    );

    final r = await ApiService.appInit(forceRefresh: true);
    expect(r.isFailure, isTrue);
  });
}
