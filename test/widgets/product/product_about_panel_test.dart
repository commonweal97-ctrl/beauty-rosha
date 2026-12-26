import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/widgets/product/product_about_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

ProductDetail _product({
  String? description,
  Map<String, dynamic>? attributes,
  String? sku,
}) => ProductDetail(
  id: 1,
  name: 'Товар',
  slug: 'tovar',
  price: 100,
  stock: 5,
  description: description,
  attributes: attributes,
  sku: sku,
);

Widget _wrap(ProductDetail product) =>
    pumpApp(SizedBox(height: 800, child: ProductAboutPanel(product: product)));

void main() {
  testWidgets('рендер: О товаре + Характеристики', (tester) async {
    await tester.pumpWidget(_wrap(_product()));
    await tester.pump();

    expect(find.text('О товаре'), findsOneWidget);
    expect(find.text('Характеристики'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
  });

  testWidgets('description есть -> Описание + без HTML-тегов', (tester) async {
    await tester.pumpWidget(
      _wrap(_product(description: '<p>Краткое <b>описание</b></p>')),
    );
    await tester.pump();

    expect(find.text('Описание'), findsOneWidget);
    expect(find.text('Краткое описание'), findsOneWidget);
    expect(find.textContaining('<p>'), findsNothing);
  });

  testWidgets('description пустой -> нет «Описание»', (tester) async {
    await tester.pumpWidget(_wrap(_product(description: '')));
    await tester.pump();

    expect(find.text('Описание'), findsNothing);
  });

  testWidgets('attributes: _labels маппинг + фильтр пустых', (tester) async {
    await tester.pumpWidget(
      _wrap(
        _product(
          attributes: {
            'cvet': 'Красный',
            'obem': '8 мл',
            'strana': 'Россия',
            'unknown_key': 'значение',
            'empty': '',
            'nullv': null,
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Цвет'), findsOneWidget);
    expect(find.text('Красный'), findsOneWidget);
    expect(find.text('Объем'), findsOneWidget);
    expect(find.text('8 мл'), findsOneWidget);
    expect(find.text('Страна'), findsOneWidget);
    expect(find.text('unknown_key'), findsOneWidget);
    expect(find.text('empty'), findsNothing);
    expect(find.text('nullv'), findsNothing);
  });

  testWidgets('sku есть -> Артикул + значение', (tester) async {
    await tester.pumpWidget(_wrap(_product(sku: 'ART-123')));
    await tester.pump();

    expect(find.text('Артикул'), findsOneWidget);
    expect(find.text('ART-123'), findsOneWidget);
  });

  testWidgets('sku null -> нет «Артикул»', (tester) async {
    await tester.pumpWidget(_wrap(_product()));
    await tester.pump();

    expect(find.text('Артикул'), findsNothing);
  });

  testWidgets('крестик -> Navigator.pop', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              await showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => SizedBox(
                  height: 700,
                  child: ProductAboutPanel(product: _product()),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('О товаре'), findsNothing);
  });
}
