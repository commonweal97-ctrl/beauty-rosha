import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_item_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/pump_app.dart';

Widget _wrap(FakeCart cart, OrderItemActions actions) => MultiProvider(
  providers: [ChangeNotifierProvider<CartProvider>.value(value: cart)],
  child: pumpApp(Scaffold(body: Center(child: actions))),
);

OrderItemActions _actions({
  String status = 'completed',
  Map<String, dynamic>? item,
  bool isUnavailable = false,
  int stock = 10,
  VoidCallback? onLoad,
}) => OrderItemActions(
  item:
      item ??
      <String, dynamic>{'product_id': 1, 'name': 'P', 'is_reviewed': false},
  orderStatus: status,
  slug: 'p',
  actualPrice: 100,
  image: '',
  stock: stock,
  isUnavailable: isUnavailable,
  onLoadDetail: onLoad ?? () {},
);

void main() {
  testWidgets('completed + is_reviewed -> «Оценено»', (tester) async {
    final cart = FakeCart(0);
    await tester.pumpWidget(
      _wrap(
        cart,
        _actions(item: <String, dynamic>{'product_id': 1, 'is_reviewed': true}),
      ),
    );
    await tester.pump();
    expect(find.text('Оценено'), findsOneWidget);
    expect(find.text('★ Оценить'), findsNothing);
  });

  testWidgets('completed + not reviewed -> «★ Оценить»', (tester) async {
    final cart = FakeCart(0);
    await tester.pumpWidget(_wrap(cart, _actions()));
    await tester.pump();
    expect(find.text('★ Оценить'), findsOneWidget);
    expect(find.text('Оценено'), findsNothing);
  });

  testWidgets('isUnavailable=false + тап «В корзину» -> addItemFull', (
    tester,
  ) async {
    final cart = FakeCart(0);
    await tester.pumpWidget(_wrap(cart, _actions(stock: 5)));
    await tester.pump();

    await tester.tap(find.text('В корзину'));
    await tester.pump();

    expect(cart.addedFull.length, 1);
    expect(cart.addedFull.first.qty, 1);

    // доиграть таймеры snackbar (правило 113)
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('isUnavailable=true -> тап не вызывает addItemFull', (
    tester,
  ) async {
    final cart = FakeCart(0);
    await tester.pumpWidget(_wrap(cart, _actions(isUnavailable: true)));
    await tester.pump();

    await tester.tap(find.text('В корзину'));
    await tester.pump();
    expect(cart.addedFull, isEmpty);
  });

  testWidgets('stock=0 -> «Больше нельзя добавить», addItemFull не вызван', (
    tester,
  ) async {
    final cart = FakeCart(0);
    await tester.pumpWidget(_wrap(cart, _actions(stock: 0)));
    await tester.pump();

    await tester.tap(find.text('В корзину'));
    await tester.pump();

    expect(cart.addedFull, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
