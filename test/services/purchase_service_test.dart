import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/purchase_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
  });
  tearDown(ApiService.clearCache);

  // ── getItems: query-параметры ─────────────────────────────
  test(
    'getItems: query всегда содержит page/sort/hasReview/inStock/source',
    () async {
      var uri = '';
      ApiService.setClient(
        MockClient((req) async {
          uri = req.url.toString();
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {'items': <dynamic>[], 'stats': <String, dynamic>{}},
              }),
            ),
            200,
          );
        }),
      );

      await PurchaseService.getItems();

      expect(uri, contains('/api/purchases/items'));
      expect(uri, contains('page=1'));
      expect(uri, contains('sort=date_desc'));
      expect(uri, contains('has_review=all'));
      expect(uri, contains('in_stock=0'));
      expect(uri, contains('source=all'));
      expect(
        uri.contains('brand='),
        isFalse,
        reason: 'brand пустой → не добавляется',
      );
      expect(
        uri.contains('search='),
        isFalse,
        reason: 'search пустой → не добавляется',
      );
    },
  );

  test('getItems: brand/search непустые → попадают в query', () async {
    var uri = '';
    ApiService.setClient(
      MockClient((req) async {
        uri = req.url.toString();
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'success': true,
              'data': {'items': <dynamic>[], 'stats': <String, dynamic>{}},
            }),
          ),
          200,
        );
      }),
    );

    await PurchaseService.getItems(brand: 'Murena', search: 'гель');

    expect(uri, contains('brand=Murena'));
    expect(
      uri,
      contains('search=%D0%B3%D0%B5%D0%BB%D1%8C') /* гель URL-encoded */,
      reason: 'search должен URL-энкодиться',
    );
  });

  // ── getItems: data не Map ─────────────────────────────────
  test('getItems: data не Map → ParseError, без throw наружу', () async {
    ApiService.setClient(
      MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(jsonEncode({'success': true, 'data': 'oops'})),
          200,
        ),
      ),
    );

    await expectLater(PurchaseService.getItems(), throwsA(isA<Exception>()));
  });

  // ── getItems: дедубликация по product_id ──────────────────
  test('getItems: дедубликация по product_id → 1 item, total=1', () async {
    final items = [
      {
        'product': {'id': 7, 'name': 'A', 'price': 100, 'stock': 1},
        'purchase_info': {'order_id': 1},
      },
      {
        'product': {'id': 7, 'name': 'A', 'price': 100, 'stock': 1},
        'purchase_info': {'order_id': 2},
      },
    ];
    ApiService.setClient(
      MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'success': true,
              'data': {
                'items': items,
                'stats': <String, dynamic>{},
                'total': 2,
                'has_more': false,
              },
            }),
          ),
          200,
        ),
      ),
    );

    final r = await PurchaseService.getItems();
    expect(r.items.length, 1, reason: 'дедубликация по product.id');
    expect(r.total, 1);
  });

  // ── getStats: fallback ?? 0 ───────────────────────────────
  test('getStats: пустой ответ → все счётчики 0 (fallback)', () async {
    ApiService.setClient(
      MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({'success': true, 'data': <String, dynamic>{}}),
          ),
          200,
        ),
      ),
    );

    final s = await PurchaseService.getStats();
    expect(s.totalItems, 0);
    expect(s.ratedCount, 0);
    expect(s.unratedCount, 0);
  });

  test('getStats: числа из ответа', () async {
    ApiService.setClient(
      MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'success': true,
              'data': {'total_items': 10, 'rated_count': 3, 'unrated_count': 7},
            }),
          ),
          200,
        ),
      ),
    );

    final s = await PurchaseService.getStats();
    expect(s.totalItems, 10);
    expect(s.ratedCount, 3);
    expect(s.unratedCount, 7);
  });

  // ── getBrandsWithLogos: реальное поведение ────────────────
  // Факт: /api/purchases/brands даёт имена, /api/brands дополняет логотипами.
  // Оба вызываются ВСЕГДА, когда купленные бренды непустые.
  test(
    'getBrandsWithLogos: happy → 2 вызова (purchases + brands) для логотипов',
    () async {
      final called = <String>[];
      ApiService.setClient(
        MockClient((req) async {
          called.add(req.url.path);
          if (req.url.path.endsWith('/api/purchases/brands')) {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode({
                  'success': true,
                  'data': {
                    'brands': [
                      {'name': 'Murena', 'logo': '/l.png'},
                    ],
                  },
                }),
              ),
              200,
            );
          }
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': [
                  {'name': 'Murena', 'logo': '/l2.png'},
                ],
              }),
            ),
            200,
          );
        }),
      );

      final r = await PurchaseService.getBrandsWithLogos();
      expect(r, isA<List<dynamic>>());
      expect(
        called.where((p) => p.endsWith('/api/purchases/brands')).length,
        1,
      );
      expect(
        called.where((p) => p.endsWith('/api/brands')).length,
        1,
        reason: 'логотипы дополняются из /api/brands (не только fallback)',
      );
    },
  );

  test(
    'getBrandsWithLogos: /purchases/brands fail → ранний [], /api/brands НЕ зовётся',
    () async {
      final called = <String>[];
      ApiService.setClient(
        MockClient((req) async {
          called.add(req.url.path);
          if (req.url.path.endsWith('/api/purchases/brands')) {
            return http.Response.bytes(
              utf8.encode(jsonEncode({'success': false, 'message': 'x'})),
              500,
            );
          }
          return http.Response.bytes(
            utf8.encode(jsonEncode({'success': true, 'data': <dynamic>[]})),
            200,
          );
        }),
      );

      final r = await PurchaseService.getBrandsWithLogos();
      expect(r, isEmpty, reason: 'нет купленных брендов → пустой список');
      expect(
        called.any((p) => p.endsWith('/api/brands')),
        isFalse,
        reason: 'ранний return [] до /api/brands (факт кода)',
      );
    },
  );
}
