import 'package:beauty_rosha/screens/checkout/widgets/order_items_block.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

Map<String, dynamic> _item(int id, String name, int qty) => {
  'product_id': id,
  'quantity': qty,
  'name': name,
  'price': 100,
  'stock': 10,
  'main_image': '',
};

FakeCart _cart(List<Map<String, dynamic>> items, {List<int>? checked}) {
  final map = <int, Map<String, dynamic>>{};
  final im = <int, int>{};
  for (final i in items) {
    final id = i['product_id'] as int;
    map[id] = i;
    im[id] = i['quantity'] as int;
  }
  final c = FakeCart(
    0,
    checked: checked ?? [for (final i in items) i['product_id'] as int],
    items: im,
  );
  c.detailsMap = map;
  return c;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('1. «Ваш заказ» при наличии checked товара', (tester) async {
    await tester.pumpWidget(
      pumpOrderItems(const OrderItemsBlock(), cart: _cart([_item(1, 'А', 1)])),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Ваш заказ'), findsOneWidget);
  });

  testWidgets('2. ×qty отображается', (tester) async {
    await tester.pumpWidget(
      pumpOrderItems(const OrderItemsBlock(), cart: _cart([_item(1, 'А', 3)])),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('×3'), findsOneWidget);
  });

  testWidgets('3. пусто -> нет «Ваш заказ»', (tester) async {
    await tester.pumpWidget(
      pumpOrderItems(const OrderItemsBlock(), cart: FakeCart(0)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Ваш заказ'), findsNothing);
  });

  testWidgets('4. unchecked товар исключён', (tester) async {
    await tester.pumpWidget(
      pumpOrderItems(
        const OrderItemsBlock(),
        cart: _cart([_item(1, 'А', 1)], checked: []),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Ваш заказ'), findsNothing);
  });

  testWidgets('5. несколько товаров -> несколько ×qty', (tester) async {
    await tester.pumpWidget(
      pumpOrderItems(
        const OrderItemsBlock(),
        cart: _cart([_item(1, 'А', 1), _item(2, 'Б', 2)]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('×1'), findsOneWidget);
    expect(find.text('×2'), findsOneWidget);
  });

  testWidgets('6. selectedIds-снапшот важнее live checkedIds', (tester) async {
    await tester.pumpWidget(
      pumpOrderItems(
        const OrderItemsBlock(selectedIds: [1]),
        cart: _cart([_item(1, 'А', 1), _item(2, 'Б', 3)], checked: [1, 2]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('×1'), findsOneWidget);
    expect(find.text('×3'), findsNothing);
  });
}
