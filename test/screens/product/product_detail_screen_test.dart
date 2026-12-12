import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Map<String, dynamic> _productJson({double price = 1000, double? sale}) => {
  'id': 1,
  'name': 'Тестовый товар',
  'slug': 'test-product',
  'sku': null,
  'price': price,
  'sale_price': sale,
  'card_price': null,
  'stock': 10,
  'main_image': 'https://cdn.example.com/p.webp',
  'main_image_card': null,
  'main_image_detail': null,
  'main_image_thumb': null,
  'main_image_original': null,
  'gallery': <dynamic>[],
  'brand': 'Brand',
  'average_rating': 4.5,
  'review_count': 10,
  'attributes': <String, dynamic>{},
  'cross_sells': <dynamic>[],
  'upsells': <dynamic>[],
  'variants': <dynamic>[],
  'reviews': <dynamic>[],
  'delivery': null,
  'badge': null,
  'badges': <String, dynamic>{},
  'purchased': false,
  'already_rated': false,
  'video_url': null,
  'sale_date_from': null,
  'sale_date_to': null,
};

Widget _wrap({FakeCart? cart}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CartProvider>.value(value: cart ?? FakeCart(0)),
    ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
    ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
    ChangeNotifierProvider<CityProvider>.value(value: FakeCity()),
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
    ),
  ],
  child: pumpApp(const ProductDetailScreen(slug: 'test-product')),
);

http.Client _mock({Map<String, dynamic>? product, int status = 200}) {
  return MockClient((req) async {
    if (req.url.path.contains('/api/products/detail')) {
      if (status != 200) return http.Response('{}', status);
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {'product': product ?? _productJson()},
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

  testWidgets('успех: название товара', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('Тестовый товар'), findsWidgets);
  });

  testWidgets('цена: 1000 ₽', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('1000'), findsWidgets);
  });

  testWidgets('sale: цена со скидкой', (tester) async {
    ApiService.setClient(_mock(product: _productJson(sale: 800)));
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('800'), findsWidgets);
  });

  testWidgets('ошибка 500: без краша', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ProductDetailScreen), findsOneWidget);
  });

  testWidgets('product detail: рендер без краша (полный)', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ProductDetailScreen), findsOneWidget);
  });
}
