import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_items_section.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/pump_app.dart';

Map<String, dynamic> _item({int qty = 2, double price = 500}) => {
  'product_id': 1,
  'name': 'Лак для ногтей',
  'price': price,
  'quantity': qty,
  'free_quantity': 0,
  'main_image': 'https://example.com/lak.png',
  'slug': 'lak-1',
  'stock': 10,
  'is_active': true,
};

Widget _wrap(Widget child) {
  return ChangeNotifierProvider<CurrencyProvider>.value(
    value: FakeCurrency('RUB', 1),
    child: pumpApp(child),
  );
}

void main() {
  setUp(() {
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
  });

  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
  });

  testWidgets('1 товар: имя + цена', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OrderItemsSection(
          items: [_item()],
          orderStatus: 'processing',
          onProductTap: (_) {},
          onLoadDetail: () {},
        ),
      ),
    );

    expect(find.text('Лак для ногтей'), findsOneWidget);
    expect(find.textContaining('1000'), findsWidgets); // displayPrice = 500 * 2
  });

  testWidgets('тап по товару -> onProductTap(slug)', (tester) async {
    String? tapped;
    await tester.pumpWidget(
      _wrap(
        OrderItemsSection(
          items: [_item()],
          orderStatus: 'processing',
          onProductTap: (s) => tapped = s,
          onLoadDetail: () {},
        ),
      ),
    );

    await tester.tap(find.text('Лак для ногтей'));
    expect(tapped, 'lak-1');
  });

  testWidgets('пустой список — нет исключений', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OrderItemsSection(
          items: const [],
          orderStatus: 'processing',
          onProductTap: (_) {},
          onLoadDetail: () {},
        ),
      ),
    );

    expect(find.byType(OrderItemsSection), findsOneWidget);
  });
}
