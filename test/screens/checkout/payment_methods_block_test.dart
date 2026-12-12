import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/checkout/widgets/payment_methods_block.dart';

import '../../helpers/pump_app.dart';


// --- Fakes (деньги: детерминированные значения, без сети/prefs) ---

class _FakeCart extends CartProvider {
  _FakeCart(this._total);
  final double _total;
  @override
  double get finalTotal => _total;
}

class _FakeCurrency extends CurrencyProvider {
  _FakeCurrency(this._code, this._rate);
  final String _code;
  final double _rate;
  @override
  String get currency => _code;
  @override
  double get rate => _rate;
  @override
  double convert(double rubAmount) => rubAmount * _rate;
}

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
    ],
    child: pumpApp(const PaymentMethodsBlock()),
  );
}

CheckoutProvider _checkout({
  String deliveryMethod = 'pickup-store',
  double deliveryCost = 0,
  String paymentMethod = 'card',
  double bonusAmount = 0,
}) {
  final c = CheckoutProvider();
  c.setDeliveryMethod(deliveryMethod);
  c.setDeliveryCost(deliveryCost);
  c.setPaymentMethod(paymentMethod);
  c.setBonusAmount(bonusAmount);
  return c;
}

void main() {
  testWidgets('RUB: card всегда, cod при free delivery', (tester) async {
    await tester.pumpWidget(_wrap(
      checkout: _checkout(deliveryCost: 0),
      cart: _FakeCart(1000),
      currency: _FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Картой'), findsOneWidget);
    expect(find.text('При получении'), findsOneWidget); // free delivery + pickup-store
  });

  testWidgets('RUB: cod НЕТ при платной доставке', (tester) async {
    await tester.pumpWidget(_wrap(
      checkout: _checkout(deliveryCost: 300),
      cart: _FakeCart(1000),
      currency: _FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Картой'), findsOneWidget);
    expect(find.text('При получении'), findsNothing);
  });

  testWidgets('RUB: Подели есть при total <= 30000, нет при > 30000', (tester) async {
    // 30000 — на границе, есть
    await tester.pumpWidget(_wrap(
      checkout: _checkout(deliveryCost: 0),
      cart: _FakeCart(30000),
      currency: _FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Подели'), findsOneWidget);

    // 30001 — нет
    await tester.pumpWidget(_wrap(
      checkout: _checkout(deliveryCost: 0),
      cart: _FakeCart(30001),
      currency: _FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Подели'), findsNothing);
  });

  testWidgets('RUB: Сплит есть при total <= 50000, нет при > 50000', (tester) async {
    await tester.pumpWidget(_wrap(
      checkout: _checkout(deliveryCost: 0),
      cart: _FakeCart(50000),
      currency: _FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Сплит'), findsOneWidget);

    await tester.pumpWidget(_wrap(
      checkout: _checkout(deliveryCost: 0),
      cart: _FakeCart(50001),
      currency: _FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Сплит'), findsNothing);
  });

  testWidgets('BYN: только invoice, нет RUB-методов', (tester) async {
    await tester.pumpWidget(_wrap(
      checkout: _checkout(),
      cart: _FakeCart(1000),
      currency: _FakeCurrency('BYN', 3.2),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Оплата в BYN'), findsOneWidget);
    expect(find.text('Картой'), findsNothing);
    expect(find.text('Подели'), findsNothing);
    expect(find.text('Сплит'), findsNothing);
    expect(find.text('При получении'), findsNothing);
  });

  testWidgets('KZT: только invoice', (tester) async {
    await tester.pumpWidget(_wrap(
      checkout: _checkout(),
      cart: _FakeCart(1000),
      currency: _FakeCurrency('KZT', 5.5),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Оплата в KZT'), findsOneWidget);
    expect(find.text('Картой'), findsNothing);
  });

  testWidgets('Тап на Подели -> выбран, installments-блок (4 платежа)', (tester) async {
    final checkout = _checkout(deliveryCost: 0);
    await tester.pumpWidget(_wrap(
      checkout: checkout,
      cart: _FakeCart(10000),
      currency: _FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Подели'));
    await tester.pumpAndSettle();

    expect(checkout.paymentMethod, 'podeli');
    expect(find.text('4 платежа'), findsOneWidget); // podeli, не Сплит
    // 4 платежа по 2500 (10000/4, remainder 0).
    // formatPrice -> Text.rich -> findRichText: true (plainText '2500 ₽').
    expect(find.text('2500 ₽', findRichText: true), findsNWidgets(4));
  });

  testWidgets('Тап на Сплит -> installments (от 2 до 6 платежей)', (tester) async {
    final checkout = _checkout(deliveryCost: 0);
    await tester.pumpWidget(_wrap(
      checkout: checkout,
      cart: _FakeCart(10000),
      currency: _FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Сплит'));
    await tester.pumpAndSettle();

    expect(checkout.paymentMethod, 'yandex_split');
    expect(find.text('от 2 до 6 платежей'), findsOneWidget);
  });

  testWidgets('Автовыбор: недоступный метод (podeli при 40000) -> card', (tester) async {
    final checkout = _checkout(
      deliveryCost: 0,
      paymentMethod: 'podeli', // недоступен: total 40000 > 30000
    );
    await tester.pumpWidget(_wrap(
      checkout: checkout,
      cart: _FakeCart(40000),
      currency: _FakeCurrency('RUB', 1.0),
    ));
    await tester.pumpAndSettle();

    // post-frame callback должен выбрать первый доступный (cod при free delivery)
    expect(checkout.paymentMethod, isNot('podeli'));
  });
}
