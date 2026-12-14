import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/widgets/cart/first_order_discount_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Widget _wrap(FakeCart cart) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CartProvider>.value(value: cart),
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
    ),
  ],
  child: pumpApp(
    const Scaffold(
      body: SizedBox(width: 600, child: FirstOrderDiscountBanner()),
    ),
  ),
);

void main() {
  testWidgets('firstOrderDiscount = 0 -> SizedBox.shrink (нет текста)', (
    tester,
  ) async {
    final cart = FakeCart(0);
    await tester.pumpWidget(_wrap(cart));
    await tester.pump();
    expect(find.text('Ваша скидка на первый заказ'), findsNothing);
  });

  testWidgets('firstOrderDiscount = 100 + info -> текст + сумма 100', (
    tester,
  ) async {
    final cart = FakeCart(0)
      ..firstOrderDiscountValue = 100
      ..firstOrderInfoValue = <String, dynamic>{
        'percent': 5,
        'max_discount': 2000,
      };
    await tester.pumpWidget(_wrap(cart));
    await tester.pump();
    expect(find.text('Ваша скидка на первый заказ'), findsOneWidget);
    expect(find.textContaining('100'), findsWidgets);
  });

  testWidgets('диалог: «не может превышать» — max_discount с сервера (2000)', (
    tester,
  ) async {
    final cart = FakeCart(0)
      ..firstOrderDiscountValue = 100
      ..firstOrderInfoValue = <String, dynamic>{
        'percent': 5,
        'max_discount': 2000,
      };
    await tester.pumpWidget(_wrap(cart));
    await tester.pump();

    // тап на info-кнопку (круглая иконка info_outline внутри GestureDetector)
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pump(const Duration(milliseconds: 100));

    // диалог: текст содержит 'не может превышать' + '2000'
    expect(find.textContaining('не может превышать'), findsOneWidget);
    expect(find.textContaining('2000'), findsWidgets);

    // закрыть диалог (чтобы не оставлять висящий overlay)
    await tester.tap(find.text('Понятно'));
    await tester.pump(const Duration(milliseconds: 100));
  });
}
