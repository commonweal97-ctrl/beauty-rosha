import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/pickup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(ApiService.clearCache);
  tearDown(ApiService.clearCache);

  test('deselect: POST /api/pickup/deselect + keep_method=true', () async {
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/pickup/deselect')) {
          body = jsonDecode(req.body) as Map<String, dynamic>;
        }
        return _json({'success': true});
      }),
    );

    final r = await PickupService.deselect();

    expect(r.isSuccess, isTrue);
    expect(body, {'keep_method': true});
  });
}
