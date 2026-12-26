import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/catalog/widgets/price_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../helpers/pump_app.dart';

Widget _host({
  required void Function(double?, double?) onApply,
  double? priceFrom,
  double? priceTo,
  bool hasActive = false,
  double? hintMinRub,
  double? hintMaxRub,
}) => MultiProvider(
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
            onPressed: () => PriceSheet.show(
              context,
              priceFrom: priceFrom,
              priceTo: priceTo,
              hasActive: hasActive,
              onApply: onApply,
              hintMinRub: hintMinRub,
              hintMaxRub: hintMaxRub,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('открывает лист: заголовок, поля, Применить', (tester) async {
    await tester.pumpWidget(_host(onApply: (_, __) {}));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Цена, ₽'), findsOneWidget);
    expect(find.text('От'), findsWidgets);
    expect(find.text('До'), findsWidgets);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Применить'), findsOneWidget);
    expect(find.text('Сбросить'), findsNothing);
  });

  testWidgets('hasActive=true -> кнопка Сбросить есть', (tester) async {
    await tester.pumpWidget(_host(onApply: (_, __) {}, hasActive: true));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Сбросить'), findsOneWidget);
  });

  testWidgets('Применить: введённые значения -> onApply(from, to)', (
    tester,
  ) async {
    double? gotFrom;
    double? gotTo;
    await tester.pumpWidget(
      _host(
        onApply: (f, t) {
          gotFrom = f;
          gotTo = t;
        },
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), '100');
    await tester.enterText(find.byType(TextField).at(1), '500');
    await tester.tap(find.text('Применить'));
    await tester.pumpAndSettle();

    expect(gotFrom, 100);
    expect(gotTo, 500);
  });

  testWidgets('Сбросить -> onApply(null, null)', (tester) async {
    double? gotFrom = 1;
    double? gotTo = 2;
    await tester.pumpWidget(
      _host(
        onApply: (f, t) {
          gotFrom = f;
          gotTo = t;
        },
        hasActive: true,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Сбросить'));
    await tester.pumpAndSettle();

    expect(gotFrom, isNull);
    expect(gotTo, isNull);
  });

  testWidgets('пустые поля -> onApply(null, null)', (tester) async {
    double? gotFrom = 1;
    double? gotTo = 2;
    await tester.pumpWidget(
      _host(
        onApply: (f, t) {
          gotFrom = f;
          gotTo = t;
        },
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Применить'));
    await tester.pumpAndSettle();

    expect(gotFrom, isNull);
    expect(gotTo, isNull);
  });

  testWidgets('предзаполнение priceFrom/priceTo', (tester) async {
    await tester.pumpWidget(
      _host(onApply: (_, __) {}, priceFrom: 100, priceTo: 500),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(fields[0].controller?.text, '100');
    expect(fields[1].controller?.text, '500');
  });
}
