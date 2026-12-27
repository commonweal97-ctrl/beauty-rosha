import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/wishlist_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int code = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  code,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(ApiService.clearCache);
  tearDown(ApiService.clearCache);

  test(
    'getItems: defaults page/limit, опциональные параметры не шлются',
    () async {
      Uri? uri;
      ApiService.setClient(
        MockClient((req) async {
          uri = req.url;
          return _json({
            'success': true,
            'data': {'items': <dynamic>[], 'total': 0},
          });
        }),
      );

      final res = await WishlistService.getItems();

      expect(res.isSuccess, isTrue);
      expect(res.valueOrNull?['data'], isA<Map<String, dynamic>>());
      expect(uri?.path, '/api/wishlist/items');
      expect(uri?.queryParameters['page'], '1');
      expect(uri?.queryParameters['limit'], '20');
      expect(uri?.queryParameters.containsKey('search'), isFalse);
      expect(uri?.queryParameters.containsKey('sort'), isFalse);
      expect(uri?.queryParameters.containsKey('in_stock'), isFalse);
    },
  );

  test('getItems: search/sort/inStock -> параметры запроса', () async {
    Uri? uri;
    ApiService.setClient(
      MockClient((req) async {
        uri = req.url;
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    await WishlistService.getItems(
      page: 3,
      limit: 10,
      search: 'крем для рук',
      sort: 'price_asc',
      inStock: true,
    );

    expect(uri?.queryParameters['page'], '3');
    expect(uri?.queryParameters['limit'], '10');
    expect(uri?.queryParameters['search'], 'крем для рук');
    expect(uri?.queryParameters['sort'], 'price_asc');
    expect(uri?.queryParameters['in_stock'], '1');
  });

  test('getItems: пустой search и inStock=false не шлются', () async {
    Uri? uri;
    ApiService.setClient(
      MockClient((req) async {
        uri = req.url;
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    await WishlistService.getItems(search: '', inStock: false);

    expect(uri?.queryParameters.containsKey('search'), isFalse);
    expect(uri?.queryParameters.containsKey('in_stock'), isFalse);
  });

  test('getItems: failure -> failure', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': false, 'message': 'fail'}, 400),
      ),
    );

    final res = await WishlistService.getItems();

    expect(res.isFailure, isTrue);
  });

  test('add: POST /add и лог wishlist_add', () async {
    final paths = <String>[];
    final bodies = <String, Map<String, dynamic>>{};
    ApiService.setClient(
      MockClient((req) async {
        paths.add(req.url.path);
        bodies[req.url.path] = jsonDecode(req.body) as Map<String, dynamic>;
        return _json({
          'success': true,
          'data': {'count': 1},
        });
      }),
    );

    final res = await WishlistService.add(42);
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(res.isSuccess, isTrue);
    expect(paths, contains('/api/wishlist/add'));
    expect(bodies['/api/wishlist/add']?['product_id'], 42);
    expect(paths, contains('/api/log/action'));
    expect(bodies['/api/log/action']?['action'], 'wishlist_add');
    expect(bodies['/api/log/action']?['entity_id'], 42);
  });

  test('add: failure не логирует действие', () async {
    final paths = <String>[];
    ApiService.setClient(
      MockClient((req) async {
        paths.add(req.url.path);
        return _json({'success': false, 'message': 'fail'}, 400);
      }),
    );

    final res = await WishlistService.add(42);
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(res.isFailure, isTrue);
    expect(paths, ['/api/wishlist/add']);
  });

  test('remove: POST /remove и лог wishlist_remove', () async {
    final paths = <String>[];
    final bodies = <String, Map<String, dynamic>>{};
    ApiService.setClient(
      MockClient((req) async {
        paths.add(req.url.path);
        bodies[req.url.path] = jsonDecode(req.body) as Map<String, dynamic>;
        return _json({
          'success': true,
          'data': {'count': 0},
        });
      }),
    );

    final res = await WishlistService.remove(7);
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(res.isSuccess, isTrue);
    expect(paths, contains('/api/wishlist/remove'));
    expect(bodies['/api/wishlist/remove']?['product_id'], 7);
    expect(paths, contains('/api/log/action'));
    expect(bodies['/api/log/action']?['action'], 'wishlist_remove');
  });

  test('remove: failure не логирует действие', () async {
    final paths = <String>[];
    ApiService.setClient(
      MockClient((req) async {
        paths.add(req.url.path);
        return _json({'success': false, 'message': 'fail'}, 400);
      }),
    );

    final res = await WishlistService.remove(7);
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(res.isFailure, isTrue);
    expect(paths, ['/api/wishlist/remove']);
  });

  test('checkBatch: пустой список -> {} без запроса', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    expect(await WishlistService.checkBatch(const []), isEmpty);
    expect(calls, 0);
  });

  test(
    'checkBatch: Map data -> Map<int, bool>, невалидные ключи пропущены',
    () async {
      Map<String, dynamic>? body;
      ApiService.setClient(
        MockClient((req) async {
          body = jsonDecode(req.body) as Map<String, dynamic>;
          return _json({
            'success': true,
            'data': {'10': true, '11': false, 'bad': true},
          });
        }),
      );

      final res = await WishlistService.checkBatch([10, 11]);

      expect(body?['product_ids'], [10, 11]);
      expect(res, {10: true, 11: false});
    },
  );

  test('checkBatch: List data -> ids = true', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({
          'success': true,
          'data': [5, '6', 'x'],
        }),
      ),
    );

    expect(await WishlistService.checkBatch([5, 6]), {5: true, 6: true});
  });

  test('checkBatch: failure -> {}', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': false, 'message': 'fail'}, 400),
      ),
    );

    expect(await WishlistService.checkBatch([1, 2]), isEmpty);
  });

  test('checkBatch: нет data -> {}', () async {
    ApiService.setClient(MockClient((req) async => _json({'success': true})));

    expect(await WishlistService.checkBatch([1]), isEmpty);
  });

  test('addBatch: пустой список -> null без запроса', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return _json({
          'success': true,
          'data': {'count': 1},
        });
      }),
    );

    expect(await WishlistService.addBatch(const []), isNull);
    expect(calls, 0);
  });

  test('addBatch: success -> count', () async {
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(req.url.path, '/api/wishlist/add-batch');
        return _json({
          'success': true,
          'data': {'count': 5},
        });
      }),
    );

    expect(await WishlistService.addBatch([1, 2]), 5);
    expect(body?['product_ids'], [1, 2]);
  });

  test('addBatch: failure -> null', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': false, 'message': 'fail'}, 400),
      ),
    );

    expect(await WishlistService.addBatch([1, 2]), isNull);
  });

  test('addBatch: нет count -> null', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': true, 'data': <String, dynamic>{}}),
      ),
    );

    expect(await WishlistService.addBatch([1]), isNull);
  });

  test('removeBatch: пустой список -> null без запроса', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return _json({
          'success': true,
          'data': {'count': 1},
        });
      }),
    );

    expect(await WishlistService.removeBatch(const []), isNull);
    expect(calls, 0);
  });

  test('removeBatch: success -> count', () async {
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(req.url.path, '/api/wishlist/remove-batch');
        return _json({
          'success': true,
          'data': {'count': 3},
        });
      }),
    );

    expect(await WishlistService.removeBatch([4, 5]), 3);
    expect(body?['product_ids'], [4, 5]);
  });

  test('removeBatch: failure -> null', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': false, 'message': 'fail'}, 400),
      ),
    );

    expect(await WishlistService.removeBatch([4]), isNull);
  });

  test('check: success true/false/missing', () async {
    Uri? uri;
    var response = <String, dynamic>{
      'success': true,
      'data': {'in_wishlist': true},
    };
    ApiService.setClient(
      MockClient((req) async {
        uri = req.url;
        return _json(response);
      }),
    );

    expect(await WishlistService.check(42), isTrue);
    expect(uri?.path, '/api/wishlist/check');
    expect(uri?.queryParameters['product_id'], '42');

    ApiService.clearCache();
    response = {
      'success': true,
      'data': {'in_wishlist': false},
    };
    expect(await WishlistService.check(42), isFalse);

    ApiService.clearCache();
    response = {'success': true, 'data': <String, dynamic>{}};
    expect(await WishlistService.check(42), isFalse);
  });

  test('check: failure -> false', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': false, 'message': 'fail'}, 400),
      ),
    );

    expect(await WishlistService.check(42), isFalse);
  });

  test('getCount: success -> count, failure -> 0, нет data -> 0', () async {
    var response = <String, dynamic>{
      'success': true,
      'data': {'count': 7},
    };
    ApiService.setClient(MockClient((req) async => _json(response)));

    expect(await WishlistService.getCount(), 7);

    ApiService.clearCache();
    response = {'success': true, 'data': <String, dynamic>{}};
    expect(await WishlistService.getCount(), 0);

    ApiService.clearCache();
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': false, 'message': 'fail'}, 400),
      ),
    );
    expect(await WishlistService.getCount(), 0);
  });
}
