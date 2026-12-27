// test/providers/cart_provider_test.dart
import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Result<Map<String, dynamic>> _ok() => const Result.success(<String, dynamic>{});
Result<Map<String, dynamic>> _fail() =>
    const Result.failure(ServerError('fake failure'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    // F-3b-fix: жёсткая очистка prefs между тестами (async-race _saveToCache)
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    // F-3b-fix-3: сброс GET-кэша ApiService между тестами (иначе тест 9
    // кладёт /api/cart/items в _cache и тест 10 его читает).
    ApiService.clearCache();

    // F-2c: изоляция от сети — вместо реального API отвечаем заглушкой.
    ApiService.setClient(
      MockClient((req) async {
        final path = req.url.path;
        if (path == '/api/promotions/cart-by-ids') {
          return http.Response(
            '{"data":{"prices":{},"is_guest":true,"total_price":0,"total_old_price":0,"promo_discount":0,"first_order_discount":0,"final_total":0,"has_card":false,"card_discount":0,"free_items":[],"promo_products":[]}}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (path == '/api/loyalty/status') {
          return http.Response(
            '{"data":{"status":"none"}}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          '{"success":true,"data":{}}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });

  tearDown(() async {
    // F-3b-fix-2: гарантированная изоляция — дожидаемся всех async-записей.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });

  CartProvider makeProvider({
    Future<Result<Map<String, dynamic>>> Function(int, {int quantity})? add,
    Future<Result<Map<String, dynamic>>> Function(int, int)? upd,
    Future<Result<Map<String, dynamic>>> Function(int)? rem,
    Future<Result<Map<String, dynamic>>> Function(List<int>)? multi,
  }) {
    return CartProvider(
      addToCartFn: add ?? (_, {quantity = 1}) async => _ok(),
      updateQuantityFn: upd ?? (_, _) async => _ok(),
      removeFromCartFn: rem ?? (_) async => _ok(),
      removeMultipleFn: multi ?? (_) async => _ok(),
    );
  }

  Map<String, dynamic> product(int id, {int stock = 10, num price = 100}) => {
    'product_id': id,
    'stock': stock,
    'price': price,
    'name': 'Product ',
  };

  test('1. recalculateLocal({}) → все суммы 0', () async {
    final p = makeProvider();
    p.recalculateLocal({});
    expect(p.totalPrice, 0);
    expect(p.totalCount, 0);
    expect(p.finalTotal, 0);
    expect(p.checkedIds, isEmpty);
  });

  test('2. addItemFull(product, 2) → qty 2, totalCount 2', () async {
    final p = makeProvider();
    p.addItemFull(product(1), 2);
    expect(p.getQuantity(1), 2);
    expect(p.totalCount, 2);
  });

  test('3. addItemFull с qty > stock → clamp до stock', () async {
    final p = makeProvider();
    p.addItemFull(product(1, stock: 3), 5);
    expect(p.getQuantity(1), 3);
    expect(p.totalCount, 3);
  });

  test('4. addItemFull второй раз → суммируется, clamp', () async {
    final p = makeProvider();
    p.addItemFull(product(1, stock: 3), 2);
    p.addItemFull(product(1, stock: 3), 5);
    expect(p.getQuantity(1), 3);
    expect(p.totalCount, 3);
  });

  test('5. updateQuantity(pid, 0) → удаление', () async {
    final p = makeProvider();
    p.addItemFull(product(1), 2);
    await p.updateQuantity(1, 0);
    expect(p.getQuantity(1), 0);
    expect(p.isInCart(1), isFalse);
    expect(p.totalCount, 0);
  });

  test('6. updateQuantity(pid, > stock) → clamp', () async {
    final p = makeProvider();
    p.addItemFull(product(1, stock: 5), 2);
    await p.updateQuantity(1, 100);
    expect(p.getQuantity(1), 5);
  });

  test('7. removeItem(pid) последнего → суммы 0, checkedIds пуст', () async {
    final p = makeProvider();
    p.addItemFull(product(1), 2);
    await p.removeItem(1);
    expect(p.items, isEmpty);
    expect(p.totalCount, 0);
    expect(p.checkedIds, isEmpty);
    expect(p.totalPrice, 0);
  });

  test('8. addItemFull rollback при failure seam', () async {
    var callCount = 0;
    final p = makeProvider(
      add: (_, {quantity = 1}) async {
        callCount++;
        return _fail();
      },
    );
    p.addItemFull(product(1), 2);
    expect(p.getQuantity(1), 2, reason: 'оптимистично добавлено');
    // ждём fire-and-forget .then
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(callCount, 1);
    expect(p.getQuantity(1), 0, reason: 'откат после failure');
    expect(p.isInCart(1), isFalse);
  });

  // ===== F-3b: loadCartCount / loadFullCart =====

  http.Response jsonResp(String body) =>
      http.Response(body, 200, headers: {'content-type': 'application/json'});

  test('9. loadCartCount: auth, сервер вернул 2 items -> totalCount=3', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/cart/items') {
          return jsonResp(
            '{"data":{"is_authenticated":true,"items":[{"product_id":1,"quantity":2,"stock":10,"price":100},{"product_id":2,"quantity":1,"stock":5,"price":50}]}}',
          );
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );
    final p = makeProvider();
    await p.loadCartCount();
    expect(p.getQuantity(1), 2);
    expect(p.getQuantity(2), 1);
    expect(p.totalCount, 3);
    expect(p.loaded, isTrue);
    expect(p.isFullyLoaded, isFalse);
  });

  test(
    '10. loadCartCount: failure getItems -> loaded=true, fallback',
    () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response('boom', 500);
        }),
      );
      final p = makeProvider();
      await p.loadCartCount();
      expect(p.loaded, isTrue);
      expect(p.totalCount, 0);
    },
  );

  test('11. loadFullCart: auth, 2 items -> fullyLoaded=true', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/cart/items') {
          return jsonResp(
            '{"data":{"is_authenticated":true,"items":[{"product_id":1,"quantity":2,"stock":10,"price":100},{"product_id":2,"quantity":1,"stock":5,"price":50}]}}',
          );
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );
    final p = makeProvider();
    await p.loadFullCart();
    expect(p.getQuantity(1), 2);
    expect(p.totalCount, 3);
    expect(p.loaded, isTrue);
    expect(p.isFullyLoaded, isTrue);
  });

  test(
    '12. loadFullCart: failure getItems -> loaded+fullyLoaded=true',
    () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response('boom', 500);
        }),
      );
      final p = makeProvider();
      await p.loadFullCart();
      expect(p.loaded, isTrue);
      expect(p.isFullyLoaded, isTrue);
      expect(p.totalCount, 0);
    },
  );

  test(
    '13. loadFullCart: auth, сервер пуст + локально есть -> sync вызван',
    () async {
      var syncCalled = false;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/cart/items') {
            return jsonResp('{"data":{"is_authenticated":true,"items":[]}}');
          }
          if (req.url.path == '/api/cart/sync') {
            syncCalled = true;
            return jsonResp('{"success":true}');
          }
          return jsonResp('{"success":true,"data":{}}');
        }),
      );
      final p = makeProvider();
      p.addItemFull(product(1), 1);
      // addItemFull -> _saveToCache() fire-and-forget; даём ему завершиться,
      // иначе loadFullCart -> _loadLocalCart() перезапишет _items пустым.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await p.loadFullCart();
      expect(
        syncCalled,
        isTrue,
        reason: 'при пустом сервере + локальных — sync',
      );
    },
  );

  test('14. loadCartCount: isFullyLoaded=false, loaded=true', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/cart/items') {
          return jsonResp('{"data":{"is_authenticated":false,"items":[]}}');
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );
    final p = makeProvider();
    await p.loadCartCount();
    expect(p.loaded, isTrue);
    expect(p.isFullyLoaded, isFalse);
  });

  test('15. loadCartCount: гость, сервер items -> merged (local qty)', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/cart/items') {
          return jsonResp(
            '{"data":{"is_authenticated":false,"items":[{"product_id":1,"quantity":5,"stock":10}]}}',
          );
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );
    final p = makeProvider();
    p.addItemFull(product(1), 2);
    await p.loadCartCount();
    // local qty приоритет (2), не серверный (5)
    expect(p.getQuantity(1), 2);
  });

  // ===== F-3h: _loadPromotions (деньги: total/promo/card/free) =====

  test('16. recalculateLocal: promotion total/promoDiscount', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/promotions/cart-by-ids') {
          return jsonResp(
            '{"data":{"prices":{},"is_guest":false,"total_price":1000,"total_old_price":1200,"promo_discount":200,"first_order_discount":0,"final_total":1000,"has_card":false,"card_discount":0,"free_items":[],"promo_products":[]}}',
          );
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );
    final p = makeProvider();
    p.addItemFull(product(1), 2);
    p.recalculateLocal({1});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(p.totalPrice, 1000.0);
    expect(p.totalOldPrice, 1200.0);
    expect(p.promoDiscount, 200.0);
    expect(p.finalTotal, 1000.0);
  });

  test('17. recalculateLocal: has_card + card_discount', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/promotions/cart-by-ids') {
          return jsonResp(
            '{"data":{"prices":{},"is_guest":false,"total_price":1000,"total_old_price":1000,"promo_discount":0,"first_order_discount":0,"final_total":900,"has_card":true,"card_discount":100,"free_items":[],"promo_products":[]}}',
          );
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );
    final p = makeProvider();
    p.addItemFull(product(1), 1);
    p.recalculateLocal({1});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(p.hasCard, isTrue);
    expect(p.cardDiscount, 100.0);
  });

  test('18. recalculateLocal: free_items -> freeItemsMap', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/promotions/cart-by-ids') {
          return jsonResp(
            '{"data":{"prices":{},"is_guest":false,"total_price":0,"total_old_price":0,"promo_discount":0,"first_order_discount":0,"final_total":0,"has_card":false,"card_discount":0,"free_items":[{"product_id":5},{"product_id":5},{"product_id":6}],"promo_products":[]}}',
          );
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );
    final p = makeProvider();
    p.addItemFull(product(1), 1);
    p.recalculateLocal({1});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(p.freeItemsMap[5], 2);
    expect(p.freeItemsMap[6], 1);
  });

  test('19. recalculateLocal({}) -> сброс сумм в 0 (без сети)', () async {
    final p = makeProvider();
    p.addItemFull(product(1), 2);
    p.recalculateLocal({});
    expect(p.totalPrice, 0.0);
    expect(p.promoDiscount, 0.0);
    expect(p.finalTotal, 0.0);
    expect(p.checkedIds, isEmpty);
  });

  test(
    '20. removeMultiple([1, 2]) → items пуст, totalCount 0, seam вызван',
    () async {
      final calls = <List<int>>[];
      final p = makeProvider(
        multi: (ids) async {
          calls.add(ids);
          return _ok();
        },
      );
      p.addItemFull(product(1), 1);
      p.addItemFull(product(2), 1);
      await p.removeMultiple([1, 2]);
      expect(p.items, isEmpty);
      expect(p.totalCount, 0);
      expect(calls, [
        [1, 2],
      ]);
    },
  );

  test('21. removeMultiple([]) → seam НЕ вызван (guard)', () async {
    final calls = <List<int>>[];
    final p = makeProvider(
      multi: (ids) async {
        calls.add(ids);
        return _ok();
      },
    );
    await p.removeMultiple([]);
    expect(calls, isEmpty);
  });

  test(
    '22. removeMultiple: failure seam → локально всё равно чистит',
    () async {
      final p = makeProvider(multi: (_) async => _fail());
      p.addItemFull(product(1), 1);
      p.addItemFull(product(2), 1);
      await p.removeMultiple([1, 2]);
      expect(p.items, isEmpty);
      expect(p.totalCount, 0);
    },
  );

  test(
    'getters: details/firstOrderDiscount/firstOrderInfo/promoProducts по умолчанию',
    () {
      final p = makeProvider();
      expect(p.details, isEmpty);
      expect(p.firstOrderDiscount, 0.0);
      expect(p.firstOrderInfo, isNull);
      expect(p.promoProducts, isEmpty);
      expect(p.isItemChecked(1), isFalse);
    },
  );

  test('details: после addItemFull содержит продукт', () {
    final p = makeProvider();
    p.addItemFull(product(1, stock: 5), 1);
    expect(p.details[1]?['product_id'], 1);
    expect(p.details[1]?['stock'], 5);
  });

  test('recalculateLocal({}): пустая корзина → суммы 0', () {
    final p = makeProvider();
    p.recalculateLocal({});
    expect(p.totalCount, 0);
    expect(p.totalPrice, 0.0);
    expect(p.finalTotal, 0.0);
  });

  test('recalculateLocal({}): после removeItem всё 0', () async {
    final p = makeProvider();
    p.addItemFull(product(1), 2);
    await p.removeItem(1);
    p.recalculateLocal({});
    expect(p.totalCount, 0);
    expect(p.finalTotal, 0.0);
  });
  // ===== Ozon-fix (14.12.2026): sale_discount + potential_card_discount (с сервера) =====

  test(
    '23. promoData: sale_discount + potential_card_discount парсятся',
    () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/promotions/cart-by-ids') {
            return jsonResp(
              '{"data":{"prices":{},"is_guest":false,"total_price":1000,"total_old_price":1200,"sale_discount":200,"potential_card_discount":60,"promo_discount":0,"first_order_discount":0,"final_total":1000,"has_card":false,"card_discount":0,"free_items":[],"promo_products":[]}}',
            );
          }
          return jsonResp('{"success":true,"data":{}}');
        }),
      );
      final p = makeProvider();
      p.addItemFull(product(1), 1);
      p.recalculateLocal({1});
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(p.saleDiscount, 200.0);
      expect(p.potentialCardDiscount, 60.0);
    },
  );

  test('24. promoData без sale_discount/potential_card_discount -> 0', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/promotions/cart-by-ids') {
          return jsonResp(
            '{"data":{"prices":{},"is_guest":false,"total_price":1000,"total_old_price":1200,"promo_discount":0,"first_order_discount":0,"final_total":1000,"has_card":false,"card_discount":0,"free_items":[],"promo_products":[]}}',
          );
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );
    final p = makeProvider();
    p.addItemFull(product(1), 1);
    p.recalculateLocal({1});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(p.saleDiscount, 0.0);
    expect(p.potentialCardDiscount, 0.0);
  });

  test('25. reset() обнуляет saleDiscount/potentialCardDiscount', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/promotions/cart-by-ids') {
          return jsonResp(
            '{"data":{"prices":{},"is_guest":false,"total_price":1000,"total_old_price":1200,"sale_discount":200,"potential_card_discount":60,"promo_discount":0,"first_order_discount":0,"final_total":1000,"has_card":false,"card_discount":0,"free_items":[],"promo_products":[]}}',
          );
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );
    final p = makeProvider();
    p.addItemFull(product(1), 1);
    p.recalculateLocal({1});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(p.saleDiscount, 200.0);
    expect(p.potentialCardDiscount, 60.0);

    p.reset();
    expect(p.saleDiscount, 0.0);
    expect(p.potentialCardDiscount, 0.0);
  });

  test(
    '26. potential_card_discount для владельца Б-карты = 0 (с сервера)',
    () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/promotions/cart-by-ids') {
            return jsonResp(
              '{"data":{"prices":{},"is_guest":false,"total_price":1000,"total_old_price":1000,"sale_discount":0,"potential_card_discount":0,"promo_discount":0,"first_order_discount":0,"final_total":900,"has_card":true,"card_discount":100,"free_items":[],"promo_products":[]}}',
            );
          }
          return jsonResp('{"success":true,"data":{}}');
        }),
      );
      final p = makeProvider();
      p.addItemFull(product(1), 1);
      p.recalculateLocal({1});
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(p.hasCard, isTrue);
      expect(p.potentialCardDiscount, 0.0);
    },
  );

  // ===== Checkout selection retention (27.12.2026) =====

  const promoEmpty =
      '{"data":{"prices":{},"is_guest":false,"total_price":0,"total_old_price":0,"promo_discount":0,"first_order_discount":0,"final_total":0,"has_card":false,"card_discount":0,"free_items":[],"promo_products":[]}}';

  test(
    '27. явный выбор сохраняется в loadFullCart/loadCartCount/syncFromServer',
    () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/cart/items') {
            return jsonResp(
              '{"data":{"is_authenticated":true,"items":['
              '{"product_id":1,"quantity":1,"stock":10,"price":100},'
              '{"product_id":2,"quantity":2,"stock":10,"price":200},'
              '{"product_id":3,"quantity":1,"stock":10,"price":300}]}}',
            );
          }
          if (req.url.path == '/api/promotions/cart-by-ids') {
            return jsonResp(promoEmpty);
          }
          if (req.url.path == '/api/loyalty/status') {
            return jsonResp('{"data":{"status":"none"}}');
          }
          return jsonResp('{"success":true,"data":{}}');
        }),
      );
      final p = makeProvider();
      await p.loadFullCart();
      expect(p.checkedIds, {1, 2, 3});

      p.toggleItem(2); // пользователь снял галочку
      expect(p.checkedIds, {1, 3});

      await p.syncFromServer();
      expect(p.checkedIds, {1, 3});

      await p.loadFullCart();
      expect(p.checkedIds, {1, 3});

      await p.loadCartCount();
      expect(p.checkedIds, {1, 3});
      expect(
        p.itemsPayload(p.checkedIds.toList()).map((e) => e['product_id']),
        [1, 3],
      );
    },
  );

  test(
    '28. reload дропает недоступные/удалённые и не отмечает новые товары',
    () async {
      var call = 0;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/cart/items') {
            call++;
            if (call == 1) {
              return jsonResp(
                '{"data":{"is_authenticated":true,"items":['
                '{"product_id":1,"quantity":1,"stock":10,"price":100},'
                '{"product_id":2,"quantity":1,"stock":10,"price":200}]}}',
              );
            }
            return jsonResp(
              '{"data":{"is_authenticated":true,"items":['
              '{"product_id":1,"quantity":1,"stock":10,"price":100},'
              '{"product_id":2,"quantity":1,"stock":0,"price":200},'
              '{"product_id":4,"quantity":1,"stock":10,"price":400}]}}',
            );
          }
          if (req.url.path == '/api/promotions/cart-by-ids') {
            return jsonResp(promoEmpty);
          }
          if (req.url.path == '/api/loyalty/status') {
            return jsonResp('{"data":{"status":"none"}}');
          }
          return jsonResp('{"success":true,"data":{}}');
        }),
      );
      final p = makeProvider();
      await p.loadFullCart();
      expect(p.checkedIds, {1, 2});

      p.toggleItem(1); // выбран только 2
      expect(p.checkedIds, {2});

      await p.syncFromServer();
      // 2 стал недоступен -> снят; 4 новый -> сам не отметился
      expect(p.checkedIds, isEmpty);
    },
  );

  test('29. toggleAll(false) сохраняется после syncFromServer', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/cart/items') {
          return jsonResp(
            '{"data":{"is_authenticated":true,"items":['
            '{"product_id":1,"quantity":1,"stock":10,"price":100},'
            '{"product_id":2,"quantity":1,"stock":10,"price":200}]}}',
          );
        }
        if (req.url.path == '/api/promotions/cart-by-ids') {
          return jsonResp(promoEmpty);
        }
        if (req.url.path == '/api/loyalty/status') {
          return jsonResp('{"data":{"status":"none"}}');
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );
    final p = makeProvider();
    await p.loadFullCart();
    p.toggleAll(selectAll: false);
    expect(p.checkedIds, isEmpty);

    await p.syncFromServer();
    expect(p.checkedIds, isEmpty);
  });

  test(
    '30. reset() сбрасывает явный выбор -> следующий load = все доступные',
    () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/cart/items') {
            return jsonResp(
              '{"data":{"is_authenticated":true,"items":['
              '{"product_id":1,"quantity":1,"stock":10,"price":100},'
              '{"product_id":2,"quantity":1,"stock":10,"price":200}]}}',
            );
          }
          if (req.url.path == '/api/promotions/cart-by-ids') {
            return jsonResp(promoEmpty);
          }
          if (req.url.path == '/api/loyalty/status') {
            return jsonResp('{"data":{"status":"none"}}');
          }
          return jsonResp('{"success":true,"data":{}}');
        }),
      );
      final p = makeProvider();
      await p.loadFullCart();
      p.toggleItem(2);
      expect(p.checkedIds, {1});

      p.reset();
      await p.loadFullCart();
      expect(p.checkedIds, {1, 2});
    },
  );

  test(
    '31. снятие всех галочек сохраняет totalCount/бейдж и hasCard',
    () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/promotions/cart-by-ids') {
            return jsonResp(
              '{"data":{"prices":{},"is_guest":false,"total_price":1000,'
              '"total_old_price":1200,"sale_discount":100,'
              '"potential_card_discount":50,"promo_discount":100,'
              '"first_order_discount":0,"final_total":900,"has_card":true,'
              '"card_discount":100,"free_items":[],"promo_products":[]}}',
            );
          }
          return jsonResp('{"success":true,"data":{}}');
        }),
      );
      final p = makeProvider();
      p.addItemFull(product(1), 2);
      p.recalculateLocal({1});
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(p.hasCard, isTrue);
      expect(p.finalTotal, 900.0);

      p.recalculateLocal({});
      expect(p.checkedIds, isEmpty);
      expect(p.totalCount, 2, reason: 'бейдж считает товары, не галочки');
      expect(p.totalPrice, 0.0);
      expect(p.saleDiscount, 0.0);
      expect(p.potentialCardDiscount, 0.0);
      expect(p.finalTotal, 0.0);
      expect(p.hasCard, isTrue, reason: 'статус Б-карты не зависит от выбора');
    },
  );

  test(
    '32. loadFullCart считает акции только по сохранённому выбору',
    () async {
      final promoBodies = <Map<String, dynamic>>[];
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/cart/items') {
            return jsonResp(
              '{"data":{"is_authenticated":true,"items":['
              '{"product_id":1,"quantity":1,"stock":10,"price":100},'
              '{"product_id":2,"quantity":2,"stock":10,"price":200},'
              '{"product_id":3,"quantity":1,"stock":10,"price":300}]}}',
            );
          }
          if (req.url.path == '/api/promotions/cart-by-ids') {
            promoBodies.add(
              Map<String, dynamic>.from(
                req.body.isEmpty
                    ? const <String, dynamic>{}
                    : (jsonDecode(req.body) as Map),
              ),
            );
            return jsonResp(promoEmpty);
          }
          if (req.url.path == '/api/loyalty/status') {
            return jsonResp('{"data":{"status":"none"}}');
          }
          return jsonResp('{"success":true,"data":{}}');
        }),
      );
      final p = makeProvider();
      await p.loadFullCart();
      p.toggleItem(2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(p.checkedIds, {1, 3});
      promoBodies.clear();

      await p.loadFullCart();
      expect(p.checkedIds, {1, 3});
      expect(promoBodies, isNotEmpty);
      expect(promoBodies.last['product_ids'], [1, 3]);
    },
  );

  test('33. устаревший ответ акций не перезаписывает новый выбор', () async {
    final p = makeProvider();
    p.addItemFull(product(1), 1);
    p.addItemFull(product(2), 1);
    await Future<void>.delayed(const Duration(milliseconds: 40));

    final completers = <Completer<http.Response>>[];
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/promotions/cart-by-ids') {
          final c = Completer<http.Response>();
          completers.add(c);
          return c.future;
        }
        return jsonResp('{"success":true,"data":{}}');
      }),
    );

    p.recalculateLocal({1});
    await Future<void>.delayed(Duration.zero);
    p.recalculateLocal({2});
    await Future<void>.delayed(Duration.zero);
    expect(completers, hasLength(2));

    // Новый запрос ({2}) пришёл первым.
    completers[1].complete(
      jsonResp(
        '{"data":{"prices":{},"is_guest":false,"total_price":200,'
        '"total_old_price":200,"promo_discount":0,"first_order_discount":0,'
        '"final_total":200,"has_card":false,"card_discount":0,'
        '"free_items":[],"promo_products":[]}}',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(p.finalTotal, 200.0);

    // Старый запрос ({1}) вернулся позже — игнорируем.
    completers[0].complete(
      jsonResp(
        '{"data":{"prices":{},"is_guest":false,"total_price":100,'
        '"total_old_price":100,"promo_discount":0,"first_order_discount":0,'
        '"final_total":100,"has_card":false,"card_discount":0,'
        '"free_items":[],"promo_products":[]}}',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(p.finalTotal, 200.0);
  });

  test(
    '34. removeMultiple оставляет бейдж и сбрасывает суммы без выбранных',
    () async {
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/promotions/cart-by-ids') {
            return jsonResp(
              '{"data":{"prices":{},"is_guest":false,"total_price":500,'
              '"total_old_price":500,"promo_discount":0,'
              '"first_order_discount":0,"final_total":500,"has_card":false,'
              '"card_discount":0,"free_items":[],"promo_products":[]}}',
            );
          }
          return jsonResp('{"success":true,"data":{}}');
        }),
      );
      final p = makeProvider();
      p.addItemFull(product(1), 1);
      p.addItemFull(product(2), 2);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      p.toggleItem(2); // выбран только 1
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(p.finalTotal, 500.0);

      await p.removeMultiple([1]);
      expect(p.items.keys, [2]);
      expect(p.checkedIds, isEmpty);
      expect(p.totalCount, 2);
      expect(p.totalPrice, 0.0);
      expect(p.finalTotal, 0.0);
    },
  );
}
