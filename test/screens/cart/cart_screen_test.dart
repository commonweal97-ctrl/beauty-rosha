import 'package:beauty_rosha/screens/cart/cart_screen.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/pump_app.dart';

Map<String, dynamic> _item(int id, String name, double price, int qty) => {
  'product_id': id,
  'quantity': qty,
  'name': name,
  'price': price,
  'stock': 10,
  'main_image': 'https://example.com/$id.webp',
};

FakeCart _cartWith(List<Map<String, dynamic>> items, {double total = 0}) {
  final detailMap = <int, Map<String, dynamic>>{};
  final itemMap = <int, int>{};
  for (final i in items) {
    final id = i['product_id'] as int;
    detailMap[id] = i;
    itemMap[id] = i['quantity'] as int;
  }
  final cart = FakeCart(
    total,
    checked: [for (final i in items) i['product_id'] as int],
    items: itemMap,
  );
  cart.detailsMap = detailMap;
  return cart;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
  });

  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
  });

  testWidgets('1. пустая корзина', (tester) async {
    final cart = FakeCart(0);
    cart.detailsMap = {};
    await tester.pumpWidget(pumpCartScreen(const CartScreen(), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('В корзине пока пусто'), findsOneWidget);
  });

  testWidgets('2. товары рендерятся (имена)', (tester) async {
    final cart = _cartWith([
      _item(1, 'Товар А', 100, 1),
      _item(2, 'Товар Б', 200, 1),
    ], total: 300);
    await tester.pumpWidget(pumpCartScreen(const CartScreen(), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Товар А'), findsWidgets);
    expect(find.text('Товар Б'), findsWidgets);
  });

  testWidgets('3. удаление -> removeItem', (tester) async {
    final cart = _cartWith([_item(1, 'Товар А', 100, 1)], total: 100);
    await tester.pumpWidget(pumpCartScreen(const CartScreen(), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    // свайп влево, чтобы открыть «удалить»
    final itemFinder = find.text('Товар А').first;
    await tester.drag(itemFinder, const Offset(-200, 0));
    await tester.pump(const Duration(milliseconds: 300));
    // тап «Удалить» (текст в красной зоне)
    final del = find.text('Удалить');
    if (del.evaluate().isNotEmpty) {
      await tester.tap(del.first);
    } else {
      // fallback: прямой вызов через кнопку удаления (иконка)
      final delIcon = find.byIcon(Icons.delete);
      if (delIcon.evaluate().isNotEmpty) await tester.tap(delIcon.first);
    }
    await tester.pump(const Duration(milliseconds: 400));
    expect(cart.removed, contains(1));
  });

  testWidgets('4. итог (finalTotal) показан', (tester) async {
    final cart = _cartWith([_item(1, 'Товар А', 100, 1)], total: 100);
    await tester.pumpWidget(pumpCartScreen(const CartScreen(), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    // finalTotal=100 должен где-то быть в тексте
    expect(find.textContaining('100'), findsWidgets);
  });

  testWidgets('5. loaded=false -> спиннер', (tester) async {
    final cart = FakeCart(0);
    cart.loadedValue = false;
    await tester.pumpWidget(pumpCartScreen(const CartScreen(), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });

  testWidgets('6. чекбокс -> toggleItem (без ошибок)', (tester) async {
    final cart = _cartWith([_item(1, 'Товар А', 100, 1)], total: 100);
    await tester.pumpWidget(pumpCartScreen(const CartScreen(), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    final cb = find.byType(Checkbox);
    expect(cb, findsWidgets);
    await tester.tap(cb.first);
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('7. removeSelected -> диалог -> removeMultiple', (tester) async {
    final cart = _cartWith([
      _item(1, 'Товар А', 100, 1),
      _item(2, 'Товар Б', 200, 1),
    ], total: 300);
    await tester.pumpWidget(pumpCartScreen(const CartScreen(), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    // верхняя кнопка удаления выбранных (первая Icons.delete_outline)
    await tester.tap(find.byIcon(Icons.delete_outline).last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Удалить выбранные?'), findsOneWidget);
    // подтвердить
    await tester.tap(find.text('Удалить').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(cart.removedMultiple, isNotEmpty);
    expect(cart.removedMultiple.first, containsAll(<int>[1, 2]));
  });

  testWidgets('8. plural: 1 товар -> «1 товар будет удалён»', (tester) async {
    final cart = _cartWith([_item(1, 'Товар А', 100, 1)], total: 100);
    await tester.pumpWidget(pumpCartScreen(const CartScreen(), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byIcon(Icons.delete_outline).last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('1 товар будет удалён'), findsOneWidget);
  });

  testWidgets('9. plural: 5 товаров -> «5 товаров будет удалено»', (
    tester,
  ) async {
    final cart = _cartWith([
      for (var i = 1; i <= 5; i++) _item(i, 'Товар $i', 100, 1),
    ], total: 500);
    await tester.pumpWidget(pumpCartScreen(const CartScreen(), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byIcon(Icons.delete_outline).last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('5 товаров будет удалено'), findsOneWidget);
  });

  testWidgets('10. свайп -> панель «В избранное» видна', (tester) async {
    final cart = _cartWith([_item(1, 'Товар А', 100, 1)], total: 100);
    await tester.pumpWidget(pumpCartScreen(const CartScreen(), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.drag(find.text('Товар А').first, const Offset(-200, 0));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('В избранное'), findsWidgets);
  });
}
