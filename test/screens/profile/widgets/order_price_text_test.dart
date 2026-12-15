import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_price_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/pump_app.dart';

Widget _wrap(Widget child, FakeCurrency currency) {
  return ChangeNotifierProvider<CurrencyProvider>.value(
    value: currency,
    child: pumpApp(child),
  );
}

void main() {
  testWidgets('RUB: целое без копеек + символ', (tester) async {
    await tester.pumpWidget(
      _wrap(const OrderPriceText(price: 1000), FakeCurrency('RUB', 1)),
    );

    expect(find.textContaining('1000'), findsOneWidget);
    expect(find.textContaining('₽'), findsOneWidget);
  });

  testWidgets('BYN: 2 знака + NBRB-шрифт', (tester) async {
    await tester.pumpWidget(
      _wrap(const OrderPriceText(price: 1000), FakeCurrency('BYN', 30)),
    );

    expect(find.textContaining('33.33'), findsOneWidget);
    expect(find.textContaining('\u{E901}'), findsOneWidget);
  });

  testWidgets('prefix + decoration', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const OrderPriceText(
          price: 500,
          prefix: '−',
          decoration: TextDecoration.lineThrough,
        ),
        FakeCurrency('RUB', 1),
      ),
    );

    expect(find.textContaining('−'), findsOneWidget);
    expect(find.textContaining('500'), findsOneWidget);
  });
}
