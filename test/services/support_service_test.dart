import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/support_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Client _mock({int status = 200}) {
  return MockClient((req) async {
    if (req.url.path.contains('/api/support/toggle-status')) {
      if (status != 200) return http.Response('{}', status);
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {'status': 'open'},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response('{"success":true}', 200);
  });
}

void main() {
  setUp(() {
    ApiService.resetCookiesLoading();
    ApiService.clearCache();
    ApiService.client = _mock();
  });
  tearDown(() => ApiService.resetClient);

  test('toggleStatus 200 -> success', () async {
    final result = await SupportService.toggleStatus(1);
    expect(result.isSuccess, isTrue);
    expect(result.valueOrNull?['success'], isTrue);
  });

  test('toggleStatus 500 -> failure', () async {
    ApiService.client = _mock(status: 500);
    final result = await SupportService.toggleStatus(1);
    expect(result.isFailure, isTrue);
  });
}
