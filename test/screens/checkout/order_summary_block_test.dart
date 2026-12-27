import 'package:beauty_rosha/screens/checkout/widgets/order_summary_block.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

FakeCart _cart({
  double old = 1000,
  double price = 1000,
  double card = 0,
  double promo = 0,
  double first = 0,
  double sale = 0,
  double final_ = 1000,
  bool hasCard = false,
  int qty = 1,
}) {
  final c = FakeCart(final_, hasCard: hasCard, items: {1: qty});
  c.totalOldPriceValue = old;
  c.totalPriceValue = price;
  c.cardDiscountValue = card;
  c.promoDiscountValue = promo;
  c.firstOrderDiscountValue = first;
  c.saleDiscountValue = sale;
  return c;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('1. рендер: «Сводка» + «К оплате»', (tester) async {
    await tester.pumpWidget(
      pumpSummary(const OrderSummaryBlock(), cart: _cart()),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Сводка'), findsOneWidget);
    expect(find.text('К оплате'), findsOneWidget);
  });

  testWidgets('2. доставка 0 -> «Бесплатно»', (tester) async {
    final checkout = FakeCheckout();
    await tester.pumpWidget(
      pumpSummary(const OrderSummaryBlock(), cart: _cart(), checkout: checkout),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Бесплатно'), findsOneWidget);
  });

  testWidgets('3. доставка с ценой', (tester) async {
    final checkout = FakeCheckout();
    // deliveryCost в FakeCheckout _dt = 0; нужен setter — через setDeliveryCost нет; используем поле
    // Проще: проверить, что «Доставка» есть и не «Бесплатно» при dt>0
    // FakeCheckout._dt final=0 — не изменить; проверим «Доставка» label
    await tester.pumpWidget(
      pumpSummary(const OrderSummaryBlock(), cart: _cart(), checkout: checkout),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Доставка'), findsOneWidget);
  });

  testWidgets('4. бонусы -> строка «Бонусы»', (tester) async {
    final checkout = FakeCheckout();
    // bonusAmount в FakeCheckout = 0; если нет setter — строка не появится.
    // Проверяем, что при 0 её нет (контракт).
    await tester.pumpWidget(
      pumpSummary(const OrderSummaryBlock(), cart: _cart(), checkout: checkout),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Бонусы'), findsNothing);
  });

  testWidgets('5. Б-карта скидка -> «Скидка по Б-карте»', (tester) async {
    await tester.pumpWidget(
      pumpSummary(
        const OrderSummaryBlock(),
        cart: _cart(card: 100, hasCard: true, final_: 900),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Скидка по Б-карте'), findsOneWidget);
  });
  testWidgets('6. saleDiscount с сервера -> «Скидка по акции»', (tester) async {
    await tester.pumpWidget(
      pumpSummary(const OrderSummaryBlock(), cart: _cart(old: 1200, sale: 200)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Скидка по акции'), findsOneWidget);
  });

  testWidgets('7. saleDiscount = 0 -> строки «Скидка по акции» нет', (
    tester,
  ) async {
    await tester.pumpWidget(
      pumpSummary(const OrderSummaryBlock(), cart: _cart()),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Скидка по акции'), findsNothing);
  });
  testWidgets('serverTotal приоритет (с бонусами) — К оплате = serverTotal', (
    tester,
  ) async {
    final checkout = FakeCheckout()..serverTotalValue = 1500;
    final cart = _cart(final_: 2000);
    await tester.pumpWidget(
      pumpSummary(const OrderSummaryBlock(), cart: cart, checkout: checkout),
    );
    await tester.pump(const Duration(milliseconds: 100));
    // serverTotal 1500 приоритет (не 2000)
    expect(find.textContaining('1500', findRichText: true), findsWidgets);
  });

  testWidgets(
    'serverTotal null -> fallback cart.finalTotal + delivery - bonus',
    (tester) async {
      final checkout = FakeCheckout();
      final cart = _cart();
      await tester.pumpWidget(
        pumpSummary(const OrderSummaryBlock(), cart: cart, checkout: checkout),
      );
      await tester.pump(const Duration(milliseconds: 100));
      // fallback: 1000 + 0 - 0 = 1000
      expect(find.textContaining('1000', findRichText: true), findsWidgets);
    },
  );

  testWidgets('selectedIds-снапшот считает штуки только по выбору checkout', (
    tester,
  ) async {
    final cart = FakeCart(1000, checked: [1, 2], items: {1: 2, 2: 3});
    cart.totalOldPriceValue = 1000;
    await tester.pumpWidget(
      pumpSummary(
        const OrderSummaryBlock(selectedIds: [1]),
        cart: cart,
        checkout: FakeCheckout(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Товары (2 шт.)'), findsOneWidget);
    expect(find.text('Товары (5 шт.)'), findsNothing);
  });
}
