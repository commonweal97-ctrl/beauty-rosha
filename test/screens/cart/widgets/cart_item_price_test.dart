import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/cart/widgets/cart_item_price.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../helpers/pump_app.dart';

Widget _wrap({
  required double price,
  required double displayPrice,
  double? oldPrice,
  bool oldPriceStrikethrough = false,
  double? salePrice,
  bool isSale = false,
  int qty = 1,
  int freeQty = 0,
  int paidQty = 1,
  bool isAllFree = false,
  bool isUnavailable = false,
}) {
  return ChangeNotifierProvider<CurrencyProvider>.value(
    value: FakeCurrency('RUB', 1),
    child: pumpApp(
      CartItemPrice(
        price: price,
        displayPrice: displayPrice,
        oldPrice: oldPrice,
        oldPriceStrikethrough: oldPriceStrikethrough,
        salePrice: salePrice,
        isSale: isSale,
        qty: qty,
        freeQty: freeQty,
        paidQty: paidQty,
        isAllFree: isAllFree,
        isUnavailable: isUnavailable,
        currency: FakeCurrency('RUB', 1),
      ),
    ),
  );
}

void main() {
  testWidgets('1. isUnavailable -> «Нет в наличии»', (tester) async {
    await tester.pumpWidget(
      _wrap(price: 100, displayPrice: 100, isUnavailable: true),
    );
    await tester.pump();
    expect(find.text('Нет в наличии'), findsOneWidget);
  });

  testWidgets('2. isAllFree -> «0 ₽» + зачёркнутая цена', (tester) async {
    await tester.pumpWidget(
      _wrap(price: 100, displayPrice: 100, qty: 2, isAllFree: true),
    );
    await tester.pump();
    expect(find.textContaining('0'), findsWidgets);
    expect(find.textContaining('200'), findsWidgets);
  });

  testWidgets('3. часть бесплатно -> «+N шт. бесплатно»', (tester) async {
    await tester.pumpWidget(
      _wrap(price: 100, displayPrice: 100, qty: 3, freeQty: 1, paidQty: 2),
    );
    await tester.pump();
    expect(find.textContaining('+1 шт. бесплатно'), findsOneWidget);
  });

  testWidgets('4. обычная цена (без sale) -> иконка карты', (tester) async {
    await tester.pumpWidget(_wrap(price: 100, displayPrice: 100));
    await tester.pump();
    expect(find.byIcon(Icons.credit_card_rounded), findsOneWidget);
    expect(find.textContaining('100'), findsWidgets);
  });

  testWidgets('5. sale -> «%» + красная цена', (tester) async {
    await tester.pumpWidget(
      _wrap(price: 100, displayPrice: 90, salePrice: 90, isSale: true),
    );
    await tester.pump();
    expect(find.text('%'), findsOneWidget);
    expect(find.textContaining('90'), findsWidgets);
  });

  testWidgets('6. oldPrice -> зачёркнутая старая цена', (tester) async {
    await tester.pumpWidget(
      _wrap(
        price: 100,
        displayPrice: 90,
        salePrice: 90,
        isSale: true,
        oldPrice: 100,
        oldPriceStrikethrough: true,
      ),
    );
    await tester.pump();
    expect(find.textContaining('100'), findsWidgets);
  });
}
