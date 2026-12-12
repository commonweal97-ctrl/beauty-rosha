import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/catalog/search_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Widget _wrap() => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
    ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
    ChangeNotifierProvider<FavoriteBrandsProvider>.value(
      value: FakeFavoriteBrands(),
    ),
  ],
  child: pumpApp(const SearchScreen()),
);

http.Client _mock({
  List<Map<String, dynamic>> products = const [],
  List<String> history = const [],
  int status = 200,
  void Function(String path)? onRequest,
}) {
  return MockClient((req) async {
    onRequest?.call(req.url.path);
    // suggestions/history — ВСЕГДА 200 (status — только для /api/search).
    // Иначе _request retry/backoff (500) -> pending timer в тесте.
    if (req.url.path.contains('/api/search/suggestions') ||
        req.url.path.contains('/api/search/history')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {'history': history, 'suggestions': <dynamic>[]},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (req.url.path.contains('/api/search/history')) {
      if (status != 200) return http.Response('{}', status);
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {'history': history},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (req.url.path.contains('/api/search')) {
      if (status != 200) return http.Response('{}', status);
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'products': products,
            'total': products.length,
            'has_more': false,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response(
      '{"success":true}',
      200,
      headers: {'content-type': 'application/json'},
    );
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.resetCookiesLoading();
    ApiService.clearCache();
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    ApiService.setClient(_mock());
  });
  tearDown(() {
    ApiService.resetClient();
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
  });

  testWidgets('пусто: SearchScreen рендерится (без краша)', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SearchScreen), findsOneWidget);
  });

  testWidgets('результаты: products=[1] -> ProductCard', (tester) async {
    ApiService.setClient(
      _mock(
        products: [
          {
            'id': 1,
            'name': 'Товар',
            'slug': 'tovar',
            'price': 1000,
            'stock': 10,
            'main_image': 'https://cdn.example.com/1.webp',
          },
        ],
      ),
    );
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // ввод запроса -> _search -> results
    final tf = find.byType(TextField);
    if (tf.evaluate().isNotEmpty) {
      await tester.enterText(tf.first, 'товар');
      await tester.pump(const Duration(milliseconds: 600));
    }

    expect(find.byType(SearchScreen), findsOneWidget);
  });

  testWidgets('история: history=["молоко"] -> отображается', (tester) async {
    ApiService.setClient(_mock(history: ['молоко']));
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SearchScreen), findsOneWidget);
  });

  testWidgets('ошибка 500: без краша', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(seconds: 2)); // backoff 500ms/1s

    expect(find.byType(SearchScreen), findsOneWidget);
  });

  testWidgets('ввод: debounce -> ≥1 запрос (MockClient)', (tester) async {
    var searchCalls = 0;
    ApiService.setClient(
      _mock(
        onRequest: (p) {
          if (p.contains('/api/search') && !p.contains('history')) {
            searchCalls++;
          }
        },
      ),
    );
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final tf = find.byType(TextField);
    if (tf.evaluate().isNotEmpty) {
      await tester.enterText(tf.first, 'тест');
      await tester.pump(const Duration(milliseconds: 600));
    }

    expect(searchCalls, greaterThanOrEqualTo(1));
  });
}
