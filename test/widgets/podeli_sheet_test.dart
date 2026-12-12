import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/widgets/product/podeli_sheet.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

Finder _textRich(String contains) => find.byWidgetPredicate((w) {
  if (w is! Text) return false;
  final t = w.data ?? w.textSpan?.toPlainText() ?? '';
  return t.contains(contains);
});

Widget _wrap(double price) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
    ),
  ],
  child: pumpApp(SizedBox(height: 800, child: PodeliSheet(price: price))),
);

void main() {
  testWidgets('monthlyPayment: 10000/4 = 2500 (формат 2500 ₽)', (tester) async {
    await tester.pumpWidget(_wrap(10000));
    await tester.pump();
    expect(_textRich('2500 ₽'), findsWidgets);
  });

  testWidgets('monthlyPayment: 10001/4 round = 2500', (tester) async {
    await tester.pumpWidget(_wrap(10001));
    await tester.pump();

    expect(_textRich('2500 ₽'), findsWidgets);
  });

  testWidgets('заголовок: «Частями ... x 4»', (tester) async {
    await tester.pumpWidget(_wrap(10000));
    await tester.pump();

    expect(find.text('Частями '), findsOneWidget);
    expect(find.text(' x 4'), findsOneWidget);
  });

  testWidgets('условия/faq: текст есть (без краша)', (tester) async {
    await tester.pumpWidget(_wrap(10000));
    await tester.pump();

    // есть условия (тексты условий) — find.byType(Text) > 0
    expect(find.byType(Text), findsWidgets);
  });

  testWidgets(
    'productImage: с картинкой -> Image/CachedNetworkImage не крашит',
    (tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<CurrencyProvider>.value(
              value: FakeCurrency('RUB', 1),
            ),
          ],
          child: pumpApp(
            const PodeliSheet(
              price: 5000,
              productImage: 'https://cdn.example.com/p.webp',
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // рендерится (без краша); цена 1250
      expect(_textRich('1250 ₽'), findsWidgets);
    },
  );
}
