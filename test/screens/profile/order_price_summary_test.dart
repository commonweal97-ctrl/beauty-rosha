import 'package:beauty_rosha/models/order_detail_view.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_price_summary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Map<String, dynamic> _order({
  double subtotal = 1000,
  double total = 1000,
  double sale = 0,
  double promo = 0,
  double loyalty = 0,
  double firstOrder = 0,
  double bonus = 0,
  double delivery = 0,
  String paymentMethod = 'card',
  String paymentStatus = 'pending',
}) => {
  'id': 1,
  'subtotal': subtotal,
  'total': total,
  'sale_discount': sale,
  'promo_discount': promo,
  'loyalty_discount': loyalty,
  'first_order_discount': firstOrder,
  'bonus_discount': bonus,
  'delivery_cost': delivery,
  'delivery_method': 'pickup-store',
  'payment_method': paymentMethod,
  'payment_status': paymentStatus,
  'status': 'processing',
  'delivery_data': <String, dynamic>{},
};

Widget _wrap(OrderPriceSummary child, FakeCurrency currency) {
  return ChangeNotifierProvider<CurrencyProvider>.value(
    value: currency,
    child: pumpApp(child),
  );
}

OrderPriceSummary _summary({int itemCount = 2, Map<String, dynamic>? order}) {
  return OrderPriceSummary(
    itemCount: itemCount,
    view: OrderDetailView.fromOrder(order ?? _order()),
  );
}

void main() {
  testWidgets('пустые скидки: itemCount, subtotal, итог, статус, карта', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(_summary(), FakeCurrency('RUB', 1)));

    expect(find.textContaining('2 товара'), findsOneWidget);
    expect(find.textContaining('1000'), findsWidgets);
    expect(find.text('Итого'), findsOneWidget);
    expect(find.text('Не оплачен'), findsOneWidget);
    expect(find.textContaining('Картой'), findsOneWidget);
    expect(find.text('Скидка по акции'), findsNothing);
    expect(find.text('Доставка'), findsNothing);
  });

  testWidgets('все скидки: 6 строк + доставка + итог', (tester) async {
    final order = _order(
      subtotal: 1340,
      total: 1060,
      sale: 100,
      promo: 50,
      loyalty: 30,
      firstOrder: 20,
      bonus: 40,
      delivery: 200,
    );
    await tester.pumpWidget(
      _wrap(_summary(order: order), FakeCurrency('RUB', 1)),
    );

    expect(find.text('Скидка по акции'), findsOneWidget);
    expect(find.text('Промо-акция'), findsOneWidget);
    expect(find.text('Скидка по Б-карте'), findsOneWidget);
    expect(find.text('Иные скидки'), findsOneWidget);
    expect(find.text('Списано бонусов'), findsOneWidget);
    expect(find.text('Доставка'), findsOneWidget);
    expect(find.text('Итого'), findsOneWidget);
    expect(find.textContaining('−'), findsWidgets);
  });

  testWidgets('isPaid: true → Оплачен', (tester) async {
    await tester.pumpWidget(
      _wrap(
        _summary(order: _order(paymentStatus: 'paid')),
        FakeCurrency('RUB', 1),
      ),
    );

    expect(find.text('Оплачен'), findsOneWidget);
    expect(find.text('Не оплачен'), findsNothing);
  });

  testWidgets('paymentMethod: invoice → По счёту', (tester) async {
    await tester.pumpWidget(
      _wrap(
        _summary(order: _order(paymentMethod: 'invoice')),
        FakeCurrency('RUB', 1),
      ),
    );

    expect(find.textContaining('По счёту'), findsOneWidget);
  });

  testWidgets('только доставка (без скидок)', (tester) async {
    await tester.pumpWidget(
      _wrap(
        _summary(order: _order(delivery: 200, total: 1200)),
        FakeCurrency('RUB', 1),
      ),
    );

    expect(find.text('Доставка'), findsOneWidget);
    expect(find.text('Скидка по акции'), findsNothing);
  });

  testWidgets('itemCount: 1 / 5 — плюрализация', (tester) async {
    await tester.pumpWidget(
      _wrap(_summary(itemCount: 1), FakeCurrency('RUB', 1)),
    );
    expect(find.textContaining('1 товар'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(_summary(itemCount: 5), FakeCurrency('RUB', 1)),
    );
    expect(find.textContaining('5 товаров'), findsOneWidget);
  });
}
