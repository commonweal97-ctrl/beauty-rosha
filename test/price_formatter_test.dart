// test/price_formatter_test.dart
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  Widget wrap(CurrencyProvider c, Widget child) => MaterialApp(
    home: ChangeNotifierProvider<CurrencyProvider>.value(
      value: c,
      child: child,
    ),
  );

  testWidgets('formatPricePlain: RUB целые', (tester) async {
    final c = CurrencyProvider()..currency = 'RUB';
    late String result;
    await tester.pumpWidget(
      wrap(
        c,
        Builder(
          builder: (ctx) {
            result = ctx.formatPricePlain(1999);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(result, '1999 ₽');
  });

  testWidgets('formatPricePlain: BYN 2 знака', (tester) async {
    final c = CurrencyProvider()..currency = 'BYN';
    late String result;
    await tester.pumpWidget(
      wrap(
        c,
        Builder(
          builder: (ctx) {
            result = ctx.formatPricePlain(100);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(result, '100.00 \u{E901}');
  });

  testWidgets('formatPrice (Widget): RUB текст', (tester) async {
    final c = CurrencyProvider()..currency = 'RUB';
    await tester.pumpWidget(
      wrap(c, Builder(builder: (ctx) => ctx.formatPrice(1999))),
    );
    expect(find.textContaining('1999'), findsOneWidget);
    expect(find.textContaining('₽'), findsOneWidget);
  });
}
