import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/widgets/product/podeli_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';

Finder _textRich(String contains) => find.byWidgetPredicate((w) {
  if (w is! Text) return false;
  final t = w.data ?? w.textSpan?.toPlainText() ?? '';
  return t.contains(contains);
});

Map<String, dynamic> _ins(double amount) => <String, dynamic>{
  'installments': {'amount': amount},
};

Widget _wrap(double price, {Map<String, dynamic>? podeli}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
    ),
  ],
  child: pumpApp(
    SizedBox(
      height: 800,
      child: PodeliSheet(price: price, podeli: podeli),
    ),
  ),
);

void main() {
  testWidgets('monthlyPayment: 10000 -> amount 2500 с сервера', (tester) async {
    await tester.pumpWidget(_wrap(10000, podeli: _ins(2500)));
    await tester.pump();
    expect(_textRich('2500 ₽'), findsWidgets);
  });

  testWidgets('monthlyPayment: 10001 -> amount 2500 с сервера', (tester) async {
    await tester.pumpWidget(_wrap(10001, podeli: _ins(2500)));
    await tester.pump();

    expect(_textRich('2500 ₽'), findsWidgets);
  });

  testWidgets('без installments.amount -> 0 (fallback удалён)', (tester) async {
    await tester.pumpWidget(_wrap(10000));
    await tester.pump();
    // fallback (price/4) удалён — сумма 0
    expect(_textRich('0 ₽'), findsWidgets);
    expect(_textRich('2500 ₽'), findsNothing);
  });

  testWidgets('заголовок: «Частями ... x 4»', (tester) async {
    await tester.pumpWidget(_wrap(10000, podeli: _ins(2500)));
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
            PodeliSheet(
              price: 5000,
              productImage: 'https://cdn.example.com/p.webp',
              podeli: _ins(1250),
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
