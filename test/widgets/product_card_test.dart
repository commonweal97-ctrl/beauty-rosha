import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/rateable_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

class _FakeAuth extends AuthProvider {
  @override
  bool get isLoggedIn => false;
}

class _FakeWishlist extends WishlistProvider {
  @override
  bool isInWishlist(int productId) => false;
}

class _FakeRateable extends RateableProvider {
  @override
  bool canRate(int productId) => false;
}

Product _product({
  double price = 1000,
  double? salePrice,
  double? cardPrice,
  String? badge,
  String? badgeColor,
}) => Product(
  id: 1,
  name: 'Товар',
  slug: 'tovar',
  price: price,
  salePrice: salePrice,
  cardPrice: cardPrice,
  stock: 10,
  mainImage: 'https://cdn.example.com/main.webp',
  brand: 'Brand',
  averageRating: 4.5,
  reviewCount: 10,
  badge: badge,
  badgeColor: badgeColor,
);

Widget _wrap(Product product, {FakeCart? cart}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CartProvider>.value(value: cart ?? FakeCart(0)),
    ChangeNotifierProvider<AuthProvider>.value(value: _FakeAuth()),
    ChangeNotifierProvider<WishlistProvider>.value(value: _FakeWishlist()),
    ChangeNotifierProvider<RateableProvider>.value(value: _FakeRateable()),
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
    ),
  ],
  child: pumpApp(
    SizedBox(width: 200, height: 400, child: ProductCard(product: product)),
  ),
);

Finder _textRich(String contains) => find.byWidgetPredicate((w) {
  if (w is! Text) return false;
  final t = w.data ?? w.textSpan?.toPlainText() ?? '';
  return t.contains(contains);
});

void main() {
  setUp(() {
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    // visibility_detector: таймер 500ms -> в тестах отключаем (README пакета).
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });
  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    VisibilityDetectorController.instance.updateInterval = const Duration(
      milliseconds: 500,
    );
  });

  testWidgets('цена обычная: 1000 ₽', (tester) async {
    await tester.pumpWidget(_wrap(_product()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_textRich('1000 ₽'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('sale: 800 ₽ + старая 1000 ₽ (зачёркнута)', (tester) async {
    await tester.pumpWidget(_wrap(_product(salePrice: 800)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_textRich('% 800 ₽'), findsOneWidget);
    expect(_textRich('1000 ₽'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('card: cardPrice 900 ₽ (hasActiveCard=true)', (tester) async {
    await tester.pumpWidget(
      _wrap(_product(cardPrice: 900), cart: FakeCart(0, hasCard: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('900', findRichText: true), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('badge: "ХИТ" отображается', (tester) async {
    await tester.pumpWidget(
      _wrap(_product(badge: 'ХИТ', badgeColor: '#DD1847')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('ХИТ'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('нет stock: Card рендерится без краша', (tester) async {
    await tester.pumpWidget(
      _wrap(_product(), cart: FakeCart(10, qtys: {1: 10})),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ProductCard), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 600));
  });
}
