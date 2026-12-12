import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/screens/checkout/widgets/checkout_button.dart';
import 'package:beauty_rosha/services/api_service.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/fakes.dart';

Widget _wrap({
  required CheckoutProvider checkout,
  required CartProvider cart,
  required CurrencyProvider currency,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CheckoutProvider>.value(value: checkout),
      ChangeNotifierProvider<CartProvider>.value(value: cart),
      ChangeNotifierProvider<CurrencyProvider>.value(value: currency),
      ChangeNotifierProvider<OrderRefreshProvider>(create: (_) => OrderRefreshProvider()),
    ],
    child: pumpApp(const CheckoutButton()),
  );
}

/// MockClient: initiate -> data.order_id, create -> order_id в корне.
http.Client _mock({
  required int orderId,
  int createTotal = 1000,
  int createStatus = 200,
  void Function(Map<String, dynamic> body)? onCreate,
  void Function()? onInitiate,
}) {
  return MockClient((req) async {
    if (req.url.path.endsWith('/api/orders/initiate')) {
      onInitiate?.call();
      return http.Response(
        jsonEncode({'success': true, 'data': {'order_id': orderId}}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (req.url.path.endsWith('/api/orders/create')) {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      onCreate?.call(body);
      if (createStatus != 200) {
        return http.Response(
          jsonEncode({'success': false, 'message': 'fail'}),
          createStatus,
        );
      }
      return http.Response(
        jsonEncode({'success': true, 'order_id': orderId, 'total': createTotal}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response('{}', 200);
  });
}

void main() {
  setUp(() => ApiService.clearCache());
  tearDown(() => ApiService.resetClient());

  testWidgets('pickup-store без selectedStore -> disabled, "Магазин не выбран"', (tester) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    await tester.pumpWidget(_wrap(
      checkout: checkout,
      cart: FakeCart(1000),
      currency: FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Магазин не выбран'), findsOneWidget);
  });

  testWidgets('card + bonus 500, cart 1000 -> кнопка "500 ₽" (PaymentTotal, обычная)', (tester) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('card');
    checkout.setBonusAmount(500);
    checkout.selectStore(Store(id: 1, name: 'S', address: '', phone: ''));

    await tester.pumpWidget(_wrap(
      checkout: checkout,
      cart: FakeCart(1000),
      currency: FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    // 1000 - 500 = 500 (Text.rich -> findRichText)
    expect(find.text('500 ₽', findRichText: true), findsOneWidget);
  });

  testWidgets('yandex_split + bonus 500 -> кнопка "1000 ₽" (кредит, БЕЗ бонусов)', (tester) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('yandex_split');
    checkout.setBonusAmount(500);
    checkout.selectStore(Store(id: 1, name: 'S', address: '', phone: ''));

    await tester.pumpWidget(_wrap(
      checkout: checkout,
      cart: FakeCart(1000),
      currency: FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    expect(find.text('1000 ₽', findRichText: true), findsOneWidget);
  });

  testWidgets('create-flow: initiate -> data.order_id, create -> order_id в корне', (tester) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('cod'); // cod -> ThankYou без WebView
    checkout.selectStore(Store(id: 1, name: 'S', address: '', phone: ''));

    Map<String, dynamic>? createBody;
    var initCount = 0;
    ApiService.setClient(_mock(
      orderId: 42,
      onCreate: (b) => createBody = b,
      onInitiate: () => initCount++,
    ));

    await tester.pumpWidget(_wrap(
      checkout: checkout,
      cart: FakeCart(1000),
      currency: FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Оформить заказ'));
    await tester.pumpAndSettle();

    expect(initCount, 1);
    expect(createBody, isNotNull);
    expect(createBody!['order_id'], 42);
    expect(createBody!['payment_method'], 'cod');
  });

  testWidgets('create ошибка (500) -> без navigation, snackbar', (tester) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('cod');
    checkout.selectStore(Store(id: 1, name: 'S', address: '', phone: ''));

    ApiService.setClient(_mock(orderId: 42, createStatus: 500));

    await tester.pumpWidget(_wrap(
      checkout: checkout,
      cart: FakeCart(1000),
      currency: FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Оформить заказ'));
    await tester.pumpAndSettle();

    // остались на CheckoutButton (без навигации)
    expect(find.byType(CheckoutButton), findsOneWidget);
  });

  testWidgets('double-tap: create вызван ОДИН раз (isLoading guard)', (tester) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('cod');
    checkout.selectStore(Store(id: 1, name: 'S', address: '', phone: ''));

    var createCount = 0;
    ApiService.setClient(_mock(
      orderId: 42,
      onCreate: (_) => createCount++,
    ));

    await tester.pumpWidget(_wrap(
      checkout: checkout,
      cart: FakeCart(1000),
      currency: FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Оформить заказ'));
    await tester.pump(); // _isLoading = true, до ответа
    await tester.tap(find.text('Оформить заказ'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(createCount, 1);
  });
}
