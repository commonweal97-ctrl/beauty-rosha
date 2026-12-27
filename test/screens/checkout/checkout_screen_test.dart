import 'dart:convert';
import 'dart:io';

import 'package:beauty_rosha/screens/checkout/checkout_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/pump_app.dart';

FakeCart _cart({double total = 0}) {
  final cart = FakeCart(total, checked: total > 0 ? const [1] : const []);
  cart.detailsMap = total > 0
      ? {
          1: {
            'product_id': 1,
            'quantity': 1,
            'name': 'Товар А',
            'price': total,
            'stock': 10,
          },
        }
      : {};
  return cart;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    // ApiService: тесты не должны ходить в сеть (правило 114).
    ApiService.clearCache();
    HttpOverrides.global = FakeHttpOverrides();
    ApiService.setClient(
      MockClient((req) async {
        final body = <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{},
        };
        if (req.url.path == '/api/bonus/balance') {
          body['data'] = {'points': 100, 'bonus_rate': <String, dynamic>{}};
        } else if (req.url.path == '/api/bonus/check') {
          body['data'] = {
            'max_spend_rub': 100,
            'max_spend': 100,
            'currency': 'RUB',
          };
        }
        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });

  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    HttpOverrides.global = null;
  });

  testWidgets('1. рендер: заголовок «Оформление заказа»', (tester) async {
    final checkout = FakeCheckout();
    await tester.pumpWidget(
      pumpCheckout(
        const CheckoutScreen(orderId: 1),
        cart: _cart(),
        checkout: checkout,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Оформление заказа'), findsOneWidget);
  });

  testWidgets('2. init вызван с orderId', (tester) async {
    final checkout = FakeCheckout();
    await tester.pumpWidget(
      pumpCheckout(
        const CheckoutScreen(orderId: 42),
        cart: _cart(),
        checkout: checkout,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(checkout.initCalls, 1);
  });

  testWidgets('3. cart total прокидывается в checkout', (tester) async {
    final checkout = FakeCheckout();
    await tester.pumpWidget(
      pumpCheckout(
        const CheckoutScreen(orderId: 1),
        cart: _cart(total: 500),
        checkout: checkout,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(checkout.cartTotals, contains(500));
  });

  testWidgets('4. delivery method выставляется по городу', (tester) async {
    final checkout = FakeCheckout();
    await tester.pumpWidget(
      pumpCheckout(
        const CheckoutScreen(orderId: 1),
        cart: _cart(),
        checkout: checkout,
        city: FakeCity(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    // setDeliveryMethod вызван в postFrame (или deliveryMethod уже валиден)
    expect(checkout.deliveryMethod, isNotEmpty);
  });

  testWidgets('5. пустая корзина — рендерится без краша', (tester) async {
    await tester.pumpWidget(
      pumpCheckout(const CheckoutScreen(orderId: 1), cart: _cart()),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('6. productIds-снапшот: UI показывает только выбранные товары', (
    tester,
  ) async {
    final cart = FakeCart(0, checked: [1, 2], items: {1: 2, 2: 3});
    cart.detailsMap = {
      1: {
        'product_id': 1,
        'quantity': 2,
        'name': 'Товар 1',
        'price': 100,
        'stock': 10,
      },
      2: {
        'product_id': 2,
        'quantity': 3,
        'name': 'Товар 2',
        'price': 200,
        'stock': 10,
      },
    };
    await tester.pumpWidget(
      pumpCheckout(
        const CheckoutScreen(productIds: [1]),
        cart: cart,
        checkout: FakeCheckout(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('2 товара'), findsOneWidget);
    expect(find.text('×2'), findsOneWidget);
    expect(find.text('×3'), findsNothing);
    expect(find.text('Товары (2 шт.)'), findsOneWidget);
  });
}
