import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/review_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(ApiService.clearCache);
  tearDown(ApiService.clearCache);

  test('getMyReviews: GET /api/reviews/my + forceRefresh', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/reviews/my')) {
          calls++;
          return _json({
            'success': true,
            'data': {'to_rate': <dynamic>[]},
          });
        }
        return _json({'success': true});
      }),
    );

    final r1 = await ReviewService.getMyReviews();
    final r2 = await ReviewService.getMyReviews();

    expect(r1.isSuccess, isTrue);
    expect(r2.isSuccess, isTrue);
    expect(calls, 2, reason: 'forceRefresh — не кэшируется');
  });
}
