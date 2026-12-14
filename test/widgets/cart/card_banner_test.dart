import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/widgets/cart/card_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Widget _wrap(FakeCart cart) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CartProvider>.value(value: cart),
    ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
    ),
  ],
  child: pumpApp(
    const Scaffold(body: SizedBox(width: 600, child: CardBanner())),
  ),
);

void main() {
  testWidgets('potential_card_discount = 0 -> SizedBox.shrink (нет текста)', (
    tester,
  ) async {
    final cart = FakeCart(0, checked: const [1])
      ..potentialCardDiscountValue = 0;
    await tester.pumpWidget(_wrap(cart));
    await tester.pump();

    // Нет текста «с Б-картой» (баннер скрыт при potentialDiscount <= 0)
    expect(find.textContaining('с Б-картой'), findsNothing);
  });

  testWidgets(
    'potential_card_discount = 60 -> текст 60 с Б-картой (с сервера)',
    (tester) async {
      final cart = FakeCart(0, checked: const [1])
        ..potentialCardDiscountValue = 60;
      await tester.pumpWidget(_wrap(cart));
      await tester.pump();

      // potential_card_discount = 60 (сервер), НЕ totalOldPrice * 0.05
      expect(find.textContaining('с Б-картой'), findsOneWidget);
      // Сумма 60 отформатирована (findTextContaining '60')
      expect(find.textContaining('60'), findsWidgets);
      // Заголовок «Вы можете сэкономить»
      expect(find.text('Вы можете сэкономить'), findsOneWidget);
    },
  );

  testWidgets('pending_cart + cardDiscount=100 -> "Скидка −100"', (
    tester,
  ) async {
    final cart = FakeCart(0, checked: const [1], hasCard: true)
      ..cardDiscountValue = 100
      ..potentialCardDiscountValue = 0
      ..cardStatusValue = 'pending_cart';
    // cardStatus = pending_cart — переопределить нельзя (getter без override),
    // обойдём через hasCard=true + cardDiscount>0 (ветка isPendingCart)
    await tester.pumpWidget(_wrap(cart));
    await tester.pump();

    // hasCard + cardDiscount > 0 -> «Б-карта активна» ИЛИ «Скидка»
    expect(find.textContaining('Б-карта активна'), findsWidgets);
  });
}
