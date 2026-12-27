import 'dart:convert';

import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(ApiService.clearCache);
  tearDown(ApiService.clearCache);

  test('defaults и autoLoad=false не ходит в сеть', () {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    final p = SearchProvider(autoLoad: false);

    expect(p.query, '');
    expect(p.products, isEmpty);
    expect(p.suggestions, isEmpty);
    expect(p.history, isEmpty);
    expect(p.popular, isEmpty);
    expect(p.isSearching, isFalse);
    expect(p.isLoading, isFalse);
    expect(p.hasMore, isTrue);
    expect(p.page, 1);
    expect(p.color, isNull);
    expect(p.collection, isNull);
    expect(p.stock, 'in_stock');
    expect(p.sort, 'popular');
    expect(p.brand, isNull);
    expect(p.priceFrom, isNull);
    expect(p.priceTo, isNull);
    // stock='in_stock' по умолчанию — это уже активный фильтр наличия.
    expect(p.hasAnyFilter, isTrue);
    expect(calls, 0);
  });

  test('autoLoad=true загружает popular/history через suggestions', () async {
    ApiService.setClient(
      MockClient((req) async {
        expect(req.url.path, '/api/search/suggestions');
        expect(req.url.queryParameters['q'], '');
        return _json({
          'success': true,
          'data': {
            'popular': [
              {'query': 'помада'},
            ],
            'history': ['шампунь', 'крем'],
          },
        });
      }),
    );
    final p = SearchProvider();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(p.popular, [
      {'query': 'помада'},
    ]);
    expect(p.history, ['шампунь', 'крем']);
  });

  test('onSearchChanged <2 очищает результаты и грузит popular', () async {
    final paths = <String>[];
    ApiService.setClient(
      MockClient((req) async {
        paths.add(req.url.toString());
        return _json({
          'success': true,
          'data': {
            'popular': [
              {'query': 'тушь'},
            ],
            'history': ['тени'],
          },
        });
      }),
    );
    final p = SearchProvider(autoLoad: false);
    p.onSearchChanged('a');
    expect(p.isSearching, isFalse);
    expect(p.suggestions, isEmpty);
    expect(p.products, isEmpty);
    expect(p.total, 0);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(paths.length, 1);
    expect(paths.single, contains('/api/search/suggestions'));
    expect(p.popular.length, 1);
    expect(p.history, ['тени']);
  });

  test('onSearchChanged >=2: debounce 300ms + suggestions/history', () async {
    final queries = <String>[];
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/search/suggestions') {
          queries.add(req.url.queryParameters['q'] ?? '');
          return _json({
            'success': true,
            'data': {
              'suggestions': [
                {'id': 1, 'name': 'крем'},
              ],
              'history': ['крем'],
              'popular': <dynamic>[],
            },
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    final p = SearchProvider(autoLoad: false);
    p.onSearchChanged('кр');
    expect(p.isSearching, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(queries, isEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 350));

    expect(queries, ['кр']);
    expect(p.suggestions.length, 1);
    expect(p.history, ['крем']);
    expect(p.popular, isEmpty);
    p.dispose();
  });

  test('performSearch <2 — no-op', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    final p = SearchProvider(autoLoad: false);
    await p.performSearch('a');
    expect(calls, 0);
    expect(p.query, '');
    expect(p.isSearching, isFalse);
  });

  test('performSearch: продукты, total, hasMore, фильтры в query', () async {
    Uri? searchUri;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/search') {
          searchUri = req.url;
          return _json({
            'success': true,
            'data': {
              'products': [_product(1), _product(2)],
              'total': 2,
            },
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    final p = SearchProvider(autoLoad: false);
    p.setColor('red');
    p.setCollection('spring');
    p.setStock('all');
    p.setSort('price_asc');
    p.setBrand('ACME');
    p.setPrice('100', '500');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(p.color, 'red');
    expect(p.collection, 'spring');
    expect(p.stock, 'all');
    expect(p.sort, 'price_asc');
    expect(p.brand, 'ACME');
    expect(p.priceFrom, '100');
    expect(p.priceTo, '500');
    expect(p.hasAnyFilter, isTrue);

    // setColor вызвал _search с пустым query; затем performSearch — с q.
    await p.performSearch('крем');
    expect(p.query, 'крем');
    expect(p.isSearching, isTrue);
    expect(p.isLoading, isFalse);
    expect(p.products.map((e) => e.id), [1, 2]);
    expect(p.total, 2);
    expect(p.hasMore, isFalse);
    expect(p.page, 1);
    expect(searchUri?.queryParameters['q'], 'крем');
    expect(searchUri?.queryParameters['color'], 'red');
    expect(searchUri?.queryParameters['collection'], 'spring');
    expect(searchUri?.queryParameters['brand'], 'ACME');
    expect(searchUri?.queryParameters['price_from'], '100.0');
    expect(searchUri?.queryParameters['price_to'], '500.0');
    expect(searchUri?.queryParameters['price_in'], 'user');
    // stock='all' — дефолт SearchService, поэтому параметр не отправляется.
    expect(searchUri?.queryParameters['stock'], isNull);
    expect(searchUri?.queryParameters['sort'], 'price_asc');
  });

  test('loadMore: дозагрузка страницы 2 и guard-ы', () async {
    final pages = <String>[];
    const totalProducts = 30;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/search') {
          final page = req.url.queryParameters['page'] ?? '1';
          pages.add(page);
          final start = page == '1' ? 1 : 25;
          final count = page == '1' ? 24 : 6;
          return _json({
            'success': true,
            'data': {
              'products': [for (var i = 0; i < count; i++) _product(start + i)],
              'total': totalProducts,
            },
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    final p = SearchProvider(autoLoad: false);
    await p.performSearch('шампунь');
    expect(p.products.length, 24);
    expect(p.hasMore, isTrue);
    expect(p.isLoading, isFalse);

    await p.loadMore();
    expect(pages, ['1', '2']);
    expect(p.page, 2);
    expect(p.products.length, 30);
    expect(p.hasMore, isFalse);

    await p.loadMore();
    expect(pages, ['1', '2'], reason: 'hasMore=false -> guard');
  });

  test('applyFilters/resetFilters: состояние и сброс фильтров', () async {
    ApiService.setClient(
      MockClient((req) async {
        return _json({
          'success': true,
          'data': {'products': <dynamic>[], 'total': 0},
        });
      }),
    );
    final p = SearchProvider(autoLoad: false);
    p.applyFilters(
      color: 'blue',
      collection: 'winter',
      stock: 'all',
      brand: 'B',
      priceFrom: '10',
      priceTo: '20',
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(p.color, 'blue');
    expect(p.collection, 'winter');
    expect(p.stock, 'all');
    expect(p.brand, 'B');
    expect(p.priceFrom, '10');
    expect(p.priceTo, '20');

    p.resetFilters();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(p.color, isNull);
    expect(p.collection, isNull);
    expect(p.stock, 'all');
    expect(p.brand, isNull);
    expect(p.priceFrom, isNull);
    expect(p.priceTo, isNull);
    expect(p.hasAnyFilter, isFalse);
  });

  test('setStock без stock=null сохраняет default при applyFilters', () async {
    ApiService.setClient(
      MockClient((req) async {
        return _json({
          'success': true,
          'data': {'products': <dynamic>[], 'total': 0},
        });
      }),
    );
    final p = SearchProvider(autoLoad: false);
    p.applyFilters(color: 'red');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(p.stock, 'in_stock');
    expect(p.color, 'red');
    expect(p.hasAnyFilter, isTrue);
    p.resetFilters();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(p.hasAnyFilter, isFalse);
    p.setColor('blue');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    p.setColor(null);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(p.color, isNull);
    expect(p.hasAnyFilter, isFalse);
  });

  test('clearSearch сбрасывает всё', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/search') {
          return _json({
            'success': true,
            'data': {
              'products': [_product(1)],
              'total': 1,
            },
          });
        }
        return _json({
          'success': true,
          'data': {
            'popular': <dynamic>[],
            'history': <dynamic>[],
            'suggestions': <dynamic>[],
          },
        });
      }),
    );
    final p = SearchProvider(autoLoad: false);
    await p.performSearch('крем');
    expect(p.products, isNotEmpty);
    p.clearSearch();
    expect(p.query, '');
    expect(p.isSearching, isFalse);
    expect(p.isLoading, isFalse);
    expect(p.page, 1);
    expect(p.hasMore, isTrue);
    expect(p.products, isEmpty);
    expect(p.total, 0);
    expect(p.suggestions, isEmpty);
  });

  test(
    'resetResults: no-op вне поиска и возврат к подсказкам в поиске',
    () async {
      var suggestionCalls = 0;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/search') {
            return _json({
              'success': true,
              'data': {
                'products': [_product(1)],
                'total': 1,
              },
            });
          }
          suggestionCalls++;
          return _json({
            'success': true,
            'data': {
              'suggestions': [
                {'id': 9},
              ],
              'history': ['крем'],
              'popular': <dynamic>[],
            },
          });
        }),
      );
      final p = SearchProvider(autoLoad: false);
      p.resetResults();
      expect(p.isSearching, isFalse);

      await p.performSearch('крем');
      expect(p.isSearching, isTrue);
      expect(p.products, isNotEmpty);
      p.resetResults();
      expect(p.isSearching, isFalse);
      expect(p.isLoading, isFalse);
      expect(p.products, isEmpty);
      expect(p.total, 0);
      expect(p.page, 1);
      expect(p.hasMore, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(suggestionCalls, 1);
      expect(p.suggestions.length, 1);
      p.dispose();
    },
  );

  test(
    'search failure не залипает: isLoading=false, пустые продукты',
    () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({'success': false, 'message': 'fail'}, 500),
        ),
      );
      final p = SearchProvider(autoLoad: false);
      await p.performSearch('крем');
      expect(p.products, isEmpty);
      expect(p.total, 0);
      expect(p.hasMore, isFalse);
      expect(p.isLoading, isFalse);
    },
  );
}
