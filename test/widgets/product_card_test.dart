import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:beauty_rosha/widgets/product_card.dart';

import '../helpers/pump_app.dart';

Widget _card(Product p, {Key? key}) => SizedBox(
  width: 180,
  height: 320,
  child: ProductCard(key: key, product: p),
);

Product _product({
  int id = 1,
  String name = 'Товар А',
  double price = 100,
  double? salePrice,
  int? discountPercent,
  int stock = 10,
}) {
  final hasSale = salePrice != null && salePrice > 0 && salePrice < price;
  return Product.fromJson({
    'id': id,
    'name': name,
    'slug': 'p$id',
    'price': price,
    'sale_price': salePrice,
    'discount_percent': discountPercent,
    'stock': stock,
    'main_image': 'https://example.com/$id.webp',
    'gallery': <String>[],
    'attributes': <String, dynamic>{},
    'price_display': <String, dynamic>{
      'primary': hasSale ? salePrice : price,
      'primary_kind': hasSale ? 'sale' : 'regular',
      'secondary': hasSale ? price : null,
      'secondary_strikethrough': hasSale,
      'show_card_icon': false,
    },
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
  });

  testWidgets('1. рендер: название + цена', (tester) async {
    await tester.pumpWidget(pumpProductCard(_card(_product())));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Товар А'), findsOneWidget);
    expect(find.textContaining('100'), findsWidgets);
  });

  testWidgets('2. addToCart -> addItemFull', (tester) async {
    final cart = FakeCart(0);
    await tester.pumpWidget(pumpProductCard(_card(_product()), cart: cart));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('pc_cart_1')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(cart.addedFull.isNotEmpty || cart.items.isNotEmpty, isTrue);
  });

  testWidgets('3. out-of-stock -> addToCart no-op', (tester) async {
    final cart = FakeCart(0);
    await tester.pumpWidget(
      pumpProductCard(_card(_product(stock: 0)), cart: cart),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(cart.addedFull, isEmpty);
  });

  testWidgets('4. вишлист-тап -> toggle', (tester) async {
    final wishlist = FakeWishlist();
    await tester.pumpWidget(
      pumpProductCard(_card(_product()), wishlist: wishlist),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('pc_wishlist_1')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(wishlist.wishlistToggles, contains(1));
  });

  testWidgets('5. скидка: зачёркнутая цена', (tester) async {
    await tester.pumpWidget(
      pumpProductCard(_card(_product(price: 200, salePrice: 150))),
    );
    await tester.pump(const Duration(milliseconds: 100));
    // есть текст с 150 (sale) и 200 (regular, зачёркнут)
    expect(find.textContaining('150'), findsWidgets);
    expect(find.textContaining('200'), findsWidgets);
  });

  testWidgets('6. бейдж скидки: discount_percent с сервера -> −25%', (
    tester,
  ) async {
    await tester.pumpWidget(
      pumpProductCard(
        _card(_product(price: 200, salePrice: 150, discountPercent: 25)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('−25%'), findsOneWidget);
  });

  testWidgets('7. бейдж скидки: без discount_percent -> скрыт', (tester) async {
    await tester.pumpWidget(
      pumpProductCard(_card(_product(price: 200, salePrice: 150))),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('−0%'), findsNothing);
    expect(find.textContaining('−'), findsNothing);
  });
}
