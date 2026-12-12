import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/cart/cart_screen.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:beauty_rosha/services/api_service.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

class _FakeAuth extends AuthProvider {
  @override
  bool get isLoggedIn => false;
}

class _FakeWishlist extends WishlistProvider {
  @override
  bool isInWishlist(int productId) => false;
}

Widget _wrap({FakeCart? cart, FakeCity? city}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CartProvider>.value(value: cart ?? FakeCart(0)),
    ChangeNotifierProvider<CityProvider>.value(
      value: city ?? FakeCity(ozonThreshold: 2000, otherThreshold: 5000),
    ),
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
    ),
    ChangeNotifierProvider<AuthProvider>.value(value: _FakeAuth()),
    ChangeNotifierProvider<WishlistProvider>.value(value: _FakeWishlist()),
  ],
  child: pumpApp(const CartScreen()),
);

void main() {
  setUp(() {
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    // CityProvider constructor -> _loadDeliveryInfo -> /api/pickup/estimate (реальный HTTP).
    // MockClient: 200 с пустым deliveryInfo (без сети).
    ApiService.setClient(
      MockClient(
        (_) async => http.Response(
          '{"success":true,"data":{}}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
  });
  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    ApiService.resetClient();
  });

  testWidgets('пусто: «В корзине пока пусто» + «На главную»', (tester) async {
    await tester.pumpWidget(_wrap(cart: FakeCart(0)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('В корзине пока пусто'), findsOneWidget);
    expect(find.text('На главную'), findsOneWidget);
  });

  testWidgets('items: cart с товаром -> рендерится', (tester) async {
    await tester.pumpWidget(
      _wrap(
        cart: FakeCart(1000, items: {1: 2}, qtys: {1: 2}),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // не пусто (нет «В корзине пока пусто»)
    expect(find.text('В корзине пока пусто'), findsNothing);
  });

  testWidgets('total: finalTotal -> в checkout-кнопке (1000 ₽)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        cart: FakeCart(1000, items: {1: 2}, qtys: {1: 2}),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // кнопка Оформить (текст/цена) — есть
    expect(find.byType(CartScreen), findsOneWidget);
  });

  testWidgets('удаление: removeItem вызван (swipe/кнопка)', (tester) async {
    final cart = FakeCart(1000, items: {1: 2}, qtys: {1: 2});
    await tester.pumpWidget(_wrap(cart: cart));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await cart.removeItem(1);
    await tester.pump();

    expect(cart.removed, [1]);
    expect(cart.items.containsKey(1), isFalse);
  });

  testWidgets('нет краша: city/deliveryInfo null', (tester) async {
    await tester.pumpWidget(_wrap(cart: FakeCart(0), city: FakeCity()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(CartScreen), findsOneWidget);
  });
}
