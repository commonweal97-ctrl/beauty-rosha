import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/widgets/product/podeli_banner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';

Finder _textRich(String contains) => find.byWidgetPredicate((w) {
  if (w is! Text) return false;
  final t = w.data ?? w.textSpan?.toPlainText() ?? '';
  return t.contains(contains);
});

Map<String, dynamic> _podeli({
  double? amount = 2500,
  String? title,
  String? subtitle,
}) => <String, dynamic>{
  if (amount != null) 'installments': {'amount': amount},
  if (title != null || subtitle != null)
    'widget': {
      if (title != null) 'title': title,
      if (subtitle != null) 'subtitle': subtitle,
    },
};

Widget _wrap({Map<String, dynamic>? podeli, double price = 10000}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrencyProvider>.value(
          value: FakeCurrency('RUB', 1),
        ),
      ],
      child: pumpApp(PodeliBanner(price: price, podeli: podeli)),
    );

void main() {
  testWidgets('title + subtitle + цена с сервера', (tester) async {
    await tester.pumpWidget(
      _wrap(
        podeli: _podeli(
          amount: 2500,
          title: 'Подели на 4 платежа',
          subtitle: 'Без переплат, первый платёж',
        ),
      ),
    );
    await tester.pump();

    expect(_textRich('Подели на 4 платежа'), findsOneWidget);
    // ключевой регресс: пробел между «платёж» и ценой (не «платёж2500 ₽»)
    expect(_textRich('первый платёж 2500 ₽'), findsWidgets);
    expect(_textRich('платёж2500'), findsNothing);
  });

  testWidgets('subtitle с пробелом на конце не даёт двойной пробел', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        podeli: _podeli(
          amount: 2500,
          title: 'Подели на 4 платежа',
          subtitle: 'Без переплат, первый платёж ',
        ),
      ),
    );
    await tester.pump();

    expect(_textRich('первый платёж 2500 ₽'), findsWidgets);
    expect(_textRich('платёж  2500'), findsNothing);
  });

  testWidgets('без widget — fallback title/subtitle', (tester) async {
    await tester.pumpWidget(_wrap(podeli: _podeli(amount: 2500)));
    await tester.pump();

    expect(_textRich('Подели на 4 платежа'), findsOneWidget);
    expect(_textRich('первый платёж 2500 ₽'), findsWidgets);
  });

  testWidgets('без installments.amount — баннер скрыт', (tester) async {
    await tester.pumpWidget(_wrap(podeli: _podeli(amount: null)));
    await tester.pump();

    expect(find.byType(PodeliBanner), findsOneWidget);
    expect(find.text('Подели на 4 платежа'), findsNothing);
    expect(find.byType(SizedBox), findsWidgets);
  });

  testWidgets('podeli == null — баннер скрыт', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();

    expect(find.text('Подели на 4 платежа'), findsNothing);
  });

  testWidgets('тап открывает PodeliSheet (showModalBottomSheet)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        podeli: _podeli(
          amount: 2500,
          title: 'Подели на 4 платежа',
          subtitle: 'Без переплат, первый платёж',
        ),
      ),
    );
    await tester.pump();

    await tester.tap(_textRich('Подели на 4 платежа').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // открылся шит — есть его заголовок «Частями »
    expect(find.text('Частями '), findsOneWidget);
  });
}
