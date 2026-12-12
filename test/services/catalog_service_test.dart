import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/catalog_service.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

Map<String, dynamic> _productJson(int id, {double price = 100}) => {
  'id': id,
  'name': 'Product $id',
  'price': price,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
  });
  tearDown(ApiService.clearCache);

  test('success: badges as List (else if branch)', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({
          'success': true,
          'data': {
            'products': [_productJson(1)],
            'total': 1,
            'page': 1,
            'pages': 1,
            'badges': [
              {'product_id': 1, 'text': 'SALE'},
            ],
          },
        }),
      ),
    );

    final r = await CatalogService.getProducts();
    expect(r.badges.length, 1);
    expect(r.badges.first['text'], 'SALE');
  });

  test('failure (500) -> empty CatalogResult', () async {
    ApiService.setClient(
      MockClient((req) async => _json({'success': false, 'message': 'x'}, 500)),
    );

    final r = await CatalogService.getProducts();
    expect(r.products, isEmpty);
    expect(r.total, 0);
    expect(r.page, 1);
    expect(r.pages, 1);
  });

  test('data not Map -> empty CatalogResult', () async {
    ApiService.setClient(
      MockClient((req) async => _json({'success': true, 'data': null})),
    );

    final r = await CatalogService.getProducts();
    expect(r.products, isEmpty);
    expect(r.total, 0);
  });

  test('meta null -> minPrice/maxPrice = 0', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({
          'success': true,
          'data': {
            'products': [_productJson(1)],
            'total': 1,
            'page': 1,
            'pages': 1,
          },
        }),
      ),
    );

    final r = await CatalogService.getProducts();
    expect(r.minPrice, 0.0);
    expect(r.maxPrice, 0.0);
  });

  test('params in URL', () async {
    String? url;
    ApiService.setClient(
      MockClient((req) async {
        url = req.url.toString();
        return _json({
          'success': true,
          'data': {'products': <dynamic>[], 'total': 0, 'page': 1, 'pages': 1},
        });
      }),
    );

    await CatalogService.getProducts(
      categoryId: 42,
      sort: 'price_asc',
      priceFrom: 100,
      priceTo: 500,
      brand: 'Murena',
      stock: 'in_stock',
      color: 'red',
    );

    expect(url, contains('category_id=42'));
    expect(url, contains('sort=price_asc'));
    expect(url, contains('price_from=100.0'));
    expect(url, contains('price_to=500.0'));
    expect(url, contains('brand=Murena'));
    expect(url, contains('stock=in_stock'));
    expect(url, contains('color=red'));
  });

  test('sort=popular NOT in URL (default)', () async {
    String? url;
    ApiService.setClient(
      MockClient((req) async {
        url = req.url.toString();
        return _json({
          'success': true,
          'data': {'products': <dynamic>[], 'total': 0, 'page': 1, 'pages': 1},
        });
      }),
    );

    await CatalogService.getProducts();
    expect(url, isNot(contains('sort=')));
    expect(url, isNot(contains('stock=')));
  });

  group('getBrands', () {
    test('success: List<String>', () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({
            'success': true,
            'data': ['Murena', 'Bloom'],
          }),
        ),
      );

      final r = await CatalogService.getBrands();
      expect(r, ['Murena', 'Bloom']);
    });

    test('success: List<Map> -> name fallback', () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({
            'success': true,
            'data': [
              {'name': 'A'},
              {'brand': 'B'},
            ],
          }),
        ),
      );

      final r = await CatalogService.getBrands();
      expect(r, ['A', 'B']);
    });

    test('failure -> []', () async {
      ApiService.setClient(
        MockClient((req) async => _json({'success': false}, 500)),
      );
      final r = await CatalogService.getBrands();
      expect(r, isEmpty);
    });

    test('data not List -> []', () async {
      ApiService.setClient(
        MockClient((req) async => _json({'success': true, 'data': 'oops'})),
      );
      final r = await CatalogService.getBrands();
      expect(r, isEmpty);
    });

    test('categoryId -> ?category_id= in URL', () async {
      String? url;
      ApiService.setClient(
        MockClient((req) async {
          url = req.url.toString();
          return _json({'success': true, 'data': <dynamic>[]});
        }),
      );

      await CatalogService.getBrands(categoryId: 7);
      expect(url, contains('category_id=7'));
    });
  });

  group('getBrandsList', () {
    test('success: List<Map> -> Brand.fromJson', () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({
            'success': true,
            'data': [
              {'id': 1, 'name': 'Murena', 'logo_url': 'x.png', 'initials': 'M'},
              {'id': 2, 'name': 'Bloom'},
            ],
          }),
        ),
      );

      final r = await CatalogService.getBrandsList();
      expect(r.length, 2);
      expect(r.first.id, 1);
      expect(r.first.name, 'Murena');
      expect(r.first.initials, 'M');
    });

    test('failure -> []', () async {
      ApiService.setClient(
        MockClient((req) async => _json({'success': false}, 500)),
      );
      final r = await CatalogService.getBrandsList();
      expect(r, isEmpty);
    });

    test('data not List -> []', () async {
      ApiService.setClient(
        MockClient((req) async => _json({'success': true, 'data': null})),
      );
      final r = await CatalogService.getBrandsList();
      expect(r, isEmpty);
    });
  });

  group('getCategories', () {
    test('success: List<Map> -> Category.fromJson', () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({
            'success': true,
            'data': [
              {'id': 1, 'name': 'Gel-Laki', 'slug': 'gel'},
              {'id': 2, 'name': 'Laki'},
            ],
          }),
        ),
      );

      final r = await CatalogService.getCategories();
      expect(r.length, 2);
      expect(r.first.id, 1);
      expect(r.first.name, 'Gel-Laki');
      expect(r.first.slug, 'gel');
    });

    test('failure -> []', () async {
      ApiService.setClient(
        MockClient((req) async => _json({'success': false}, 500)),
      );
      final r = await CatalogService.getCategories();
      expect(r, isEmpty);
    });

    test('data not List -> []', () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({'success': true, 'data': <String, dynamic>{}}),
        ),
      );
      final r = await CatalogService.getCategories();
      expect(r, isEmpty);
    });

    test('brand -> ?brand= (encoded) in URL', () async {
      String? url;
      ApiService.setClient(
        MockClient((req) async {
          url = req.url.toString();
          return _json({'success': true, 'data': <dynamic>[]});
        }),
      );

      await CatalogService.getCategories(brand: 'Murena');
      expect(url, contains('brand=Murena'));
    });
  });

  group('getSubcategories', () {
    test('success: data.subcategories -> Category.fromJson', () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({
            'success': true,
            'data': {
              'subcategories': [
                {'id': 10, 'name': 'Sub 1'},
                {'id': 11, 'name': 'Sub 2'},
              ],
            },
          }),
        ),
      );

      final r = await CatalogService.getSubcategories(5);
      expect(r.length, 2);
      expect(r.first.id, 10);
      expect(r.first.name, 'Sub 1');
    });

    test('failure -> []', () async {
      ApiService.setClient(
        MockClient((req) async => _json({'success': false}, 500)),
      );
      final r = await CatalogService.getSubcategories(5);
      expect(r, isEmpty);
    });

    test('data not Map -> []', () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({'success': true, 'data': <dynamic>[]}),
        ),
      );
      final r = await CatalogService.getSubcategories(5);
      expect(r, isEmpty);
    });

    test('subcategories null -> []', () async {
      ApiService.setClient(
        MockClient(
          (req) async => _json({'success': true, 'data': <String, dynamic>{}}),
        ),
      );
      final r = await CatalogService.getSubcategories(5);
      expect(r, isEmpty);
    });
  });
}
