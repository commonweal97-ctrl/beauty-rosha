import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/orders_service.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

Map<String, dynamic> _order(int id) => {
  'id': id,
  'status': 'completed',
  'total': 1000,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
  });
  tearDown(ApiService.clearCache);

  group('loadOrders', () {
    test('cache miss -> server success -> isFromCache=false', () async {
      var historyCalls = 0;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            historyCalls++;
            return _json({
              'success': true,
              'data': {
                'orders': [_order(1)],
              },
            });
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders();
      expect(r.isFromCache, isFalse);
      expect(r.data.length, 1);
      expect(r.data.first['id'], 1);
      expect(historyCalls, 1);
    });

    test('cache hit -> isFromCache=true + background refresh', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      SharedPreferences.setMockInitialValues({
        'cached_orders_data': jsonEncode([_order(2)]),
        'cached_orders_timestamp': now,
      });
      var historyCalls = 0;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            historyCalls++;
            return _json({
              'success': true,
              'data': {
                'orders': [_order(99)],
              },
            });
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders();
      expect(r.isFromCache, isTrue);
      expect(r.data.first['id'], 2);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(historyCalls, 1, reason: '_refreshInBackground fire-and-forget');
    });

    test('stale cache (>5min) -> ignored, server called', () async {
      final old = DateTime.now()
          .subtract(const Duration(minutes: 10))
          .millisecondsSinceEpoch;
      SharedPreferences.setMockInitialValues({
        'cached_orders_data': jsonEncode([_order(3)]),
        'cached_orders_timestamp': old,
      });
      var historyCalls = 0;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            historyCalls++;
            return _json({
              'success': true,
              'data': {
                'orders': [_order(4)],
              },
            });
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders();
      expect(r.isFromCache, isFalse);
      expect(r.data.first['id'], 4);
      expect(historyCalls, 1);
    });

    test('forceRefresh=true -> cache ignored', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      SharedPreferences.setMockInitialValues({
        'cached_orders_data': jsonEncode([_order(5)]),
        'cached_orders_timestamp': now,
      });
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            return _json({
              'success': true,
              'data': {
                'orders': [_order(6)],
              },
            });
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders(forceRefresh: true);
      expect(r.isFromCache, isFalse);
      expect(r.data.first['id'], 6);
    });

    test('server fail + cache -> fallback isFromCache=true', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      SharedPreferences.setMockInitialValues({
        'cached_orders_data': jsonEncode([_order(7)]),
        'cached_orders_timestamp': now,
      });
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            return _json({'success': false, 'message': 'x'}, 500);
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders();
      expect(r.isFromCache, isTrue);
      expect(r.data.first['id'], 7);
    });

    test('server fail + NO cache -> rethrow', () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({'success': false, 'message': 'down'}, 500),
        ),
      );

      expect(OrdersService.loadOrders, throwsA(isA<Exception>()));
    });
  });

  group('_fetchFromServer (via loadOrders forceRefresh)', () {
    test('history fail (500) -> rethrow', () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({'success': false, 'message': 'down'}, 500),
        ),
      );

      expect(
        () => OrdersService.loadOrders(forceRefresh: true),
        throwsA(isA<Exception>()),
      );
    });

    test('history data not Map -> throw', () async {
      ApiService.setClient(
        MockClient((req) async => _json({'success': true, 'data': 'oops'})),
      );

      expect(
        () => OrdersService.loadOrders(forceRefresh: true),
        throwsA(isA<Exception>()),
      );
    });

    test('orders empty -> [] (no batch call)', () async {
      var batchCalls = 0;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            return _json({
              'success': true,
              'data': {'orders': <dynamic>[]},
            });
          }
          if (req.url.path.endsWith('/api/orders/batch-details')) {
            batchCalls++;
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders(forceRefresh: true);
      expect(r.data, isEmpty);
      expect(batchCalls, 0);
    });

    test('orders without id -> returned as-is (no batch)', () async {
      var batchCalls = 0;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            return _json({
              'success': true,
              'data': {
                'orders': [
                  {'status': 'x'},
                ],
              },
            });
          }
          if (req.url.path.endsWith('/api/orders/batch-details')) {
            batchCalls++;
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders(forceRefresh: true);
      expect(r.data.length, 1);
      expect(batchCalls, 0);
    });

    test('batch fail -> orders without _first_image', () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            return _json({
              'success': true,
              'data': {
                'orders': [_order(1)],
              },
            });
          }
          if (req.url.path.endsWith('/api/orders/batch-details')) {
            return _json({'success': false, 'message': 'batch down'}, 500);
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders(forceRefresh: true);
      expect(r.data.length, 1);
      expect(r.data.first.containsKey('_first_image'), isFalse);
    });

    test('batch success: main_image_card -> baseUrl/card', () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            return _json({
              'success': true,
              'data': {
                'orders': [_order(1)],
              },
            });
          }
          if (req.url.path.endsWith('/api/orders/batch-details')) {
            return _json({
              'success': true,
              'data': {
                '1': [
                  {'main_image_card': 'uploads/card.webp'},
                ],
              },
            });
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders(forceRefresh: true);
      expect(
        r.data.first['_first_image'],
        '${ApiConfig.baseUrl}/uploads/card.webp',
      );
    });

    test('batch success: main_image fallback -> baseUrl/main', () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            return _json({
              'success': true,
              'data': {
                'orders': [_order(1)],
              },
            });
          }
          if (req.url.path.endsWith('/api/orders/batch-details')) {
            return _json({
              'success': true,
              'data': {
                '1': [
                  {'main_image': 'uploads/main.webp'},
                ],
              },
            });
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders(forceRefresh: true);
      expect(
        r.data.first['_first_image'],
        '${ApiConfig.baseUrl}/uploads/main.webp',
      );
    });

    test('batch success: http URL kept as-is', () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            return _json({
              'success': true,
              'data': {
                'orders': [_order(1)],
              },
            });
          }
          if (req.url.path.endsWith('/api/orders/batch-details')) {
            return _json({
              'success': true,
              'data': {
                '1': [
                  {'main_image_card': 'https://cdn.example.com/x.webp'},
                ],
              },
            });
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders(forceRefresh: true);
      expect(r.data.first['_first_image'], 'https://cdn.example.com/x.webp');
    });

    test('batch data not Map -> orders as-is', () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/orders/history')) {
            return _json({
              'success': true,
              'data': {
                'orders': [_order(1)],
              },
            });
          }
          if (req.url.path.endsWith('/api/orders/batch-details')) {
            return _json({'success': true, 'data': <dynamic>[]});
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final r = await OrdersService.loadOrders(forceRefresh: true);
      expect(r.data.length, 1);
      expect(r.data.first.containsKey('_first_image'), isFalse);
    });
  });
}
