import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/widgets/product/price_detail_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../helpers/pump_app.dart';

Finder _textRich(String contains) => find.byWidgetPredicate((w) {
  if (w is! Text) return false;
  final t = w.data ?? w.textSpan?.toPlainText() ?? '';
  return t.contains(contains);
});

Widget _wrap({
  double cardPrice = 900,
  double fullPrice = 1000,
  bool hasCard = true,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
    ),
  ],
  child: pumpApp(
    SizedBox(
      height: 800,
      child: PriceDetailSheet(
        cardPrice: cardPrice,
        fullPrice: fullPrice,
        hasCard: hasCard,
      ),
    ),
  ),
);

void main() {
  testWidgets('рендер: заголовок, цены, подписи', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();

    expect(find.text('Детализация цены'), findsOneWidget);
    expect(find.text('С Б-Картой'), findsOneWidget);
    expect(find.text('Без Б-Карты'), findsOneWidget);
    expect(_textRich('900 ₽'), findsWidgets);
    expect(_textRich('1000 ₽'), findsWidgets);
    expect(find.text('Подробнее о Б·Карте'), findsOneWidget);
  });

  testWidgets('hasCard=true -> «с учётом вашей скидки»', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();

    expect(find.text('Цены указаны с учётом вашей скидки'), findsOneWidget);
    expect(find.text('Цены указаны с учётом скидки Б·Карты'), findsNothing);
  });

  testWidgets('hasCard=false -> «с учётом скидки Б·Карты»', (tester) async {
    await tester.pumpWidget(_wrap(hasCard: false));
    await tester.pump();

    expect(find.text('Цены указаны с учётом скидки Б·Карты'), findsOneWidget);
    expect(find.text('Цены указаны с учётом вашей скидки'), findsNothing);
  });

  testWidgets('show открывает bottom sheet', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CurrencyProvider>.value(
            value: FakeCurrency('RUB', 1),
          ),
        ],
        child: pumpApp(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => PriceDetailSheet.show(
                    context,
                    cardPrice: 900,
                    fullPrice: 1000,
                    hasCard: true,
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Детализация цены'), findsOneWidget);
  });
}
