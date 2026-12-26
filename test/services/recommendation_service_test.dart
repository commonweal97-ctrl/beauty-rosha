import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/recommendation_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(ApiService.clearCache);
  tearDown(ApiService.clearCache);

  test('getUserRecommendations: GET /user + page/limit/type', () async {
    Uri? uri;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/recommendations/user')) uri = req.url;
        return _json({
          'success': true,
          'data': {'products': <dynamic>[], 'has_more': false},
        });
      }),
    );

    await RecommendationService.getUserRecommendations(
      page: 2,
      limit: 12,
      type: 'home',
    );

    expect(uri?.queryParameters['page'], '2');
    expect(uri?.queryParameters['limit'], '12');
    expect(uri?.queryParameters['type'], 'home');
  });

  test('getUserRecommendations: без type — type не передаётся', () async {
    Uri? uri;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/recommendations/user')) uri = req.url;
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    await RecommendationService.getUserRecommendations();

    expect(uri?.queryParameters['page'], '1');
    expect(uri?.queryParameters['limit'], '24');
    expect(uri?.queryParameters.containsKey('type'), isFalse);
  });

  test('getProductRecommendations: GET /product + product_id/limit', () async {
    Uri? uri;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/recommendations/product')) {
          uri = req.url;
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    await RecommendationService.getProductRecommendations(42);

    expect(uri?.queryParameters['product_id'], '42');
    expect(uri?.queryParameters['limit'], '12');
  });

  test('getPopularRecommendations: GET /popular + limit', () async {
    Uri? uri;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/recommendations/popular')) {
          uri = req.url;
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    await RecommendationService.getPopularRecommendations();

    expect(uri?.queryParameters['limit'], '24');
  });
}
