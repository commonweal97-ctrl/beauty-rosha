import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/cart_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
  });
  tearDown(ApiService.clearCache);

  test(
    'addToCart: POST /api/cart/add + body + лог действия (2 запроса)',
    () async {
      final calls = <String>[];
      Map<String, dynamic>? addBody;
      ApiService.setClient(
        MockClient((req) async {
          calls.add(req.url.path);
          if (req.url.path.endsWith('/api/cart/add')) {
            addBody = jsonDecode(req.body) as Map<String, dynamic>;
            return _json({'success': true, 'data': <String, dynamic>{}});
          }
          // /api/log/action — fire-and-forget
          return _json({'success': true});
        }),
      );

      final r = await CartService.addToCart(7, quantity: 3);
      // дать шанс unawaited(_logAction) завершиться
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(r.isSuccess, isTrue);
      expect(addBody?['product_id'], 7);
      expect(addBody?['quantity'], 3);
      expect(calls.where((p) => p.endsWith('/api/cart/add')).length, 1);
      expect(
        calls.where((p) => p.endsWith('/api/log/action')).length,
        1,
        reason: 'при success addToCart логирует действие',
      );
    },
  );

  test('addToCart: failure → лог действия НЕ шлётся', () async {
    final calls = <String>[];
    ApiService.setClient(
      MockClient((req) async {
        calls.add(req.url.path);
        if (req.url.path.endsWith('/api/cart/add')) {
          return _json({'success': false, 'message': 'x'}, 500);
        }
        return _json({'success': true});
      }),
    );

    final r = await CartService.addToCart(7);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(r.isFailure, isTrue);
    expect(
      calls.where((p) => p.endsWith('/api/log/action')).isEmpty,
      isTrue,
      reason: 'failure → без лога',
    );
  });

  test('removeFromCart: POST + product_id + лог', () async {
    final calls = <String>[];
    ApiService.setClient(
      MockClient((req) async {
        calls.add(req.url.path);
        if (req.url.path.endsWith('/api/cart/remove')) {
          return _json({'success': true});
        }
        return _json({'success': true});
      }),
    );

    final r = await CartService.removeFromCart(9);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(r.isSuccess, isTrue);
    expect(calls.where((p) => p.endsWith('/api/log/action')).length, 1);
  });

  test('updateQuantity: POST + body, БЕЗ лога', () async {
    final calls = <String>[];
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        calls.add(req.url.path);
        if (req.url.path.endsWith('/api/cart/update')) {
          body = jsonDecode(req.body) as Map<String, dynamic>;
          return _json({'success': true});
        }
        return _json({'success': true});
      }),
    );

    final r = await CartService.updateQuantity(7, 5);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(r.isSuccess, isTrue);
    expect(body?['product_id'], 7);
    expect(body?['quantity'], 5);
    expect(
      calls.where((p) => p.endsWith('/api/log/action')).isEmpty,
      isTrue,
      reason: 'updateQuantity не логирует',
    );
  });

  test('getItems: GET /api/cart/items → cart_count/items (§2.5)', () async {
    var method = '';
    ApiService.setClient(
      MockClient((req) async {
        method = req.method;
        return _json({
          'success': true,
          'cart_count': 2,
          'items': [
            {'product_id': 1, 'quantity': 2},
          ],
        });
      }),
    );

    final r = await CartService.getItems();
    expect(method, 'GET');
    expect(r.isSuccess, isTrue);
    expect(
      r.valueOrNull?['cart_count'],
      2,
      reason: '§2.5: cart_count в ответе',
    );
    expect((r.valueOrNull?['items'] as List).length, 1);
  });

  test('removeMultiple: POST + product_ids (массив)', () async {
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/cart/remove-multiple')) {
          body = jsonDecode(req.body) as Map<String, dynamic>;
          return _json({'success': true});
        }
        return _json({'success': true});
      }),
    );

    final r = await CartService.removeMultiple([1, 2, 3]);
    expect(r.isSuccess, isTrue);
    expect(body?['product_ids'], [1, 2, 3]);
  });

  test('syncCart: POST /api/cart/sync + items (§2.5)', () async {
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/cart/sync')) {
          body = jsonDecode(req.body) as Map<String, dynamic>;
          return _json({'success': true, 'cart_count': 1});
        }
        return _json({'success': true});
      }),
    );

    final items = [
      {'product_id': 1, 'quantity': 2},
      {'product_id': 2, 'quantity': 1},
    ];
    final r = await CartService.syncCart(items);
    expect(r.isSuccess, isTrue);
    expect(body?['items'], items, reason: '§2.5: sync передаёт items как есть');
  });

  test('_logAction: 500 не роняет UX (fire-and-forget)', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/cart/add')) {
          return _json({'success': true});
        }
        // /api/log/action — 500, должен быть проглочен
        return _json({'success': false, 'message': 'log down'}, 500);
      }),
    );

    // не должно бросить
    final r = await CartService.addToCart(7);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(r.isSuccess, isTrue);
  });
  test(
    'getItems: forceRefresh — каждый вызов свежий (2 запроса, не кэш)',
    () async {
      var getCount = 0;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/cart/items') {
            getCount++;
            return _json({
              'success': true,
              'data': {'items': <dynamic>[], 'total': 0, 'count': 0},
            });
          }
          return _json({'success': true});
        }),
      );

      await CartService.getItems();
      await CartService.getItems();

      // forceRefresh: true -> оба вызова идут в сеть (не кэш 60с)
      expect(getCount, 2);
    },
  );
}
