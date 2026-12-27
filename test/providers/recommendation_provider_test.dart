import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body, [int code = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  code,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _product(int id) => {
  'id': id,
  'name': 'Товар $id',
  'slug': 'product-$id',
  'price': 1000 + id,
  'stock': 5,
};

Map<String, dynamic> _page(
  List<dynamic> products, {
  Object? hasMore = false,
  int total = 0,
}) => {
  'success': true,
  'data': {'products': products, 'has_more': hasMore, 'total': total},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ApiService.clearCache();
  });

  tearDown(ApiService.clearCache);

  test('defaults и queryParams подклассов', () {
    final home = HomeRecommendationProvider();
    final profile = ProfileRecommendationProvider();
    final cart = CartRecommendationProvider();

    for (final p in [home, profile, cart]) {
      expect(p.products, isEmpty);
      expect(p.isLoading, isFalse);
      expect(p.hasMore, isTrue);
      expect(p.isLoaded, isFalse);
    }
    expect(home.queryParams, {'type': 'home'});
    expect(profile.queryParams, {'type': 'profile'});
    expect(cart.queryParams, {'type': 'cart'});
  });

  test(
    'loadRecommendations: page 1 -> products, isLoaded, hasMore=false',
    () async {
      Uri? uri;
      ApiService.setClient(
        MockClient((req) async {
          uri = req.url;
          return _json(_page([_product(1), _product(2)], total: 2));
        }),
      );
      final p = HomeRecommendationProvider();
      var notified = 0;
      p.addListener(() => notified++);

      await p.loadRecommendations();

      expect(uri?.path, '/api/recommendations/user');
      expect(uri?.queryParameters['page'], '1');
      expect(uri?.queryParameters['limit'], '24');
      expect(uri?.queryParameters['type'], 'home');
      expect(p.products.map((e) => e.id), [1, 2]);
      expect(p.isLoaded, isTrue);
      expect(p.isLoading, isFalse);
      expect(p.hasMore, isFalse);
      expect(notified, greaterThanOrEqualTo(2));
    },
  );

  test('пагинация: has_more=true -> page 2 и append', () async {
    final pages = <String>[];
    ApiService.setClient(
      MockClient((req) async {
        final page = req.url.queryParameters['page'] ?? '';
        pages.add(page);
        if (page == '1') {
          return _json(_page([_product(1)], hasMore: true, total: 2));
        }
        return _json({
          'success': true,
          'data': [_product(2)],
        });
      }),
    );
    final p = ProfileRecommendationProvider();

    await p.loadRecommendations();
    expect(p.products.map((e) => e.id), [1]);
    expect(p.hasMore, isTrue);

    await p.loadRecommendations();
    expect(pages, ['1', '2']);
    expect(p.products.map((e) => e.id), [1, 2]);
    expect(p.hasMore, isFalse);
  });

  test('24 товара без has_more -> hasMore=true, кэш сохранён', () async {
    final products = [for (var i = 1; i <= 24; i++) _product(i)];
    ApiService.setClient(MockClient((req) async => _json(_page(products))));
    final p = CartRecommendationProvider();

    await p.loadRecommendations();

    expect(p.products.length, 24);
    expect(p.hasMore, isTrue);
    expect(p.isLoaded, isTrue);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('rec_cache_user_cart');
    expect(raw, isNotNull);
    final cached = jsonDecode(raw!) as Map<String, dynamic>;
    expect((cached['products'] as List).length, 24);
  });

  test(
    'кэш: свежий отдаётся сразу, при ошибке сети продукты остаются',
    () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      SharedPreferences.setMockInitialValues({
        'rec_cache_user_home': jsonEncode({
          'ts': now,
          'products': [_product(7)],
        }),
      });
      var calls = 0;
      ApiService.setClient(
        MockClient((req) async {
          calls++;
          return _json({'success': false, 'message': 'fail'}, 400);
        }),
      );
      final p = HomeRecommendationProvider();

      await p.loadRecommendations();

      expect(calls, 1);
      expect(p.products.map((e) => e.id), [7]);
      expect(p.isLoaded, isTrue);
      expect(p.hasMore, isFalse);
    },
  );

  test('кэш: протухший (>30с) и битый JSON игнорируются', () async {
    final old = DateTime.now().millisecondsSinceEpoch - 31 * 1000;
    SharedPreferences.setMockInitialValues({
      'rec_cache_user_home': jsonEncode({
        'ts': old,
        'products': [_product(7)],
      }),
    });
    ApiService.setClient(
      MockClient((req) async => _json(_page([_product(1)]))),
    );
    final p = HomeRecommendationProvider();

    await p.loadRecommendations();

    expect(p.products.map((e) => e.id), [1]);

    ApiService.clearCache();
    SharedPreferences.setMockInitialValues({'rec_cache_user_home': 'not-json'});
    ApiService.setClient(
      MockClient((req) async => _json(_page([_product(2)]))),
    );
    final p2 = HomeRecommendationProvider();
    await p2.loadRecommendations();
    expect(p2.products.map((e) => e.id), [2]);

    ApiService.clearCache();
    SharedPreferences.setMockInitialValues({'rec_cache_user_home': '[]'});
    ApiService.setClient(
      MockClient((req) async => _json(_page([_product(3)]))),
    );
    final p3 = HomeRecommendationProvider();
    await p3.loadRecommendations();
    expect(p3.products.map((e) => e.id), [3]);
  });

  test('кэш: пустой список products в кэше игнорируется', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'rec_cache_user_home': jsonEncode({'ts': now, 'products': <dynamic>[]}),
    });
    ApiService.setClient(
      MockClient((req) async => _json(_page([_product(3)]))),
    );
    final p = HomeRecommendationProvider();

    await p.loadRecommendations();

    expect(p.products.map((e) => e.id), [3]);
  });

  test('failure -> hasMore=false, isLoading=false, дальше не грузит', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return _json({'success': false, 'message': 'fail'}, 400);
      }),
    );
    final p = HomeRecommendationProvider();

    await p.loadRecommendations();
    expect(p.hasMore, isFalse);
    expect(p.isLoading, isFalse);
    expect(p.products, isEmpty);

    await p.loadRecommendations();
    expect(calls, 1, reason: 'hasMore=false -> skip');
  });

  test('нет data -> hasMore=false', () async {
    ApiService.setClient(MockClient((req) async => _json({'success': true})));
    final p = HomeRecommendationProvider();

    await p.loadRecommendations();

    expect(p.hasMore, isFalse);
    expect(p.products, isEmpty);
    expect(p.isLoading, isFalse);
  });

  test('пустой список products -> hasMore=false, isLoaded=false', () async {
    ApiService.setClient(MockClient((req) async => _json(_page([]))));
    final p = HomeRecommendationProvider();

    await p.loadRecommendations();

    expect(p.hasMore, isFalse);
    expect(p.isLoaded, isFalse);
    expect(p.isLoading, isFalse);
    expect(p.products, isEmpty);
  });

  test('data как List (без обёртки) -> продукты распарсены', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({
          'success': true,
          'data': [_product(5)],
        }),
      ),
    );
    final p = HomeRecommendationProvider();

    await p.loadRecommendations();

    expect(p.products.map((e) => e.id), [5]);
    expect(p.isLoaded, isTrue);
    expect(p.hasMore, isFalse);
  });

  test('битый продукт -> exception перехвачен, hasMore=false', () async {
    ApiService.setClient(
      MockClient((req) async => _json(_page(['not-a-map']))),
    );
    final p = HomeRecommendationProvider();

    await p.loadRecommendations();

    expect(p.hasMore, isFalse);
    expect(p.isLoading, isFalse);
    expect(p.products, isEmpty);
  });

  test('повторный вызов во время загрузки -> skip (isLoading)', () async {
    final completer = Completer<http.Response>();
    var calls = 0;
    ApiService.setClient(
      MockClient((req) {
        calls++;
        return completer.future;
      }),
    );
    final p = HomeRecommendationProvider();

    final first = p.loadRecommendations();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(p.isLoading, isTrue);
    await p.loadRecommendations();
    expect(calls, 1);

    completer.complete(_json(_page([_product(1)])));
    await first;
    expect(p.products.map((e) => e.id), [1]);
  });

  test('dispose во время загрузки не бросает', () async {
    final completer = Completer<http.Response>();
    ApiService.setClient(MockClient((req) => completer.future));
    final p = HomeRecommendationProvider();

    final future = p.loadRecommendations();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    p.dispose();
    completer.complete(_json(_page([_product(1)])));
    await future;
  });

  test('loadSimilarProducts: success', () async {
    Uri? uri;
    ApiService.setClient(
      MockClient((req) async {
        uri = req.url;
        return _json({
          'success': true,
          'data': {
            'products': [_product(8), _product(9)],
          },
        });
      }),
    );
    final p = HomeRecommendationProvider();

    final res = await p.loadSimilarProducts(42);

    expect(uri?.path, '/api/recommendations/product');
    expect(uri?.queryParameters['product_id'], '42');
    expect(uri?.queryParameters['limit'], '12');
    expect(res.map((e) => e.id), [8, 9]);
  });

  test(
    'loadSimilarProducts: failure, нет data, пусто, List, битый -> []',
    () async {
      final p = HomeRecommendationProvider();

      ApiService.setClient(
        MockClient(
          (req) async => _json({'success': false, 'message': 'fail'}, 400),
        ),
      );
      expect(await p.loadSimilarProducts(1), isEmpty);

      ApiService.clearCache();
      ApiService.setClient(MockClient((req) async => _json({'success': true})));
      expect(await p.loadSimilarProducts(1), isEmpty);

      ApiService.clearCache();
      ApiService.setClient(
        MockClient(
          (req) async => _json({
            'success': true,
            'data': {'products': <dynamic>[]},
          }),
        ),
      );
      expect(await p.loadSimilarProducts(1), isEmpty);

      ApiService.clearCache();
      ApiService.setClient(
        MockClient(
          (req) async => _json({
            'success': true,
            'data': [_product(3)],
          }),
        ),
      );
      expect((await p.loadSimilarProducts(1)).map((e) => e.id), [3]);

      ApiService.clearCache();
      ApiService.setClient(
        MockClient(
          (req) async => _json({
            'success': true,
            'data': {
              'products': ['bad'],
            },
          }),
        ),
      );
      expect(await p.loadSimilarProducts(1), isEmpty);
    },
  );

  test('reset сбрасывает состояние и удаляет кэш', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json(_page([_product(1)], hasMore: true, total: 1)),
      ),
    );
    final p = HomeRecommendationProvider();
    await p.loadRecommendations();
    expect(p.products, isNotEmpty);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('rec_cache_user_home'), isNotNull);

    p.reset();
    expect(p.products, isEmpty);
    expect(p.isLoaded, isFalse);
    expect(p.hasMore, isTrue);
    expect(p.isLoading, isFalse);

    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(prefs.getString('rec_cache_user_home'), isNull);
  });

  test('refresh: reset + повторная загрузка', () async {
    var current = 1;
    ApiService.setClient(
      MockClient((req) async => _json(_page([_product(current)]))),
    );
    final p = HomeRecommendationProvider();
    await p.loadRecommendations();
    expect(p.products.map((e) => e.id), [1]);

    current = 9;
    await p.refresh();
    expect(p.products.map((e) => e.id), [9]);
    expect(p.isLoaded, isTrue);
  });
}
