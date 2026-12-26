import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/rateable_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/catalog/also_products_pager.dart';
import 'package:beauty_rosha/widgets/search_results.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';

class _StubSearch extends SearchProvider {
  _StubSearch({
    this.isLoadingValue = false,
    this.productsValue = const [],
    this.totalValue = 0,
  }) : super(autoLoad: false);

  final bool isLoadingValue;
  final List<Product> productsValue;
  final int totalValue;
  int loadMoreCalls = 0;

  @override
  bool get isLoading => isLoadingValue;

  @override
  bool get hasMore => false;

  @override
  List<Product> get products => productsValue;

  @override
  int get total => totalValue;

  @override
  String get query => '';

  @override
  Future<void> loadMore() async {
    loadMoreCalls++;
  }
}

class _StubPager extends AlsoProductsPager {
  _StubPager({this.productsValue = const []});

  final List<Product> productsValue;

  @override
  List<Product> get products => productsValue;

  @override
  bool get loading => false;

  @override
  bool get hasMore => false;
}

Product _p(int id) =>
    Product(id: id, name: 'Товар $id', slug: 'tovar-$id', price: 100, stock: 5);

Widget _wrap(
  _StubSearch search, {
  bool hasPrice = false,
  bool hasBrand = false,
  bool hasStock = false,
  bool hasColor = false,
  bool hasAnyFilter = false,
  VoidCallback? onPriceTap,
  VoidCallback? onBrandTap,
  VoidCallback? onStockTap,
  VoidCallback? onColorTap,
  VoidCallback? onResetTap,
  AlsoProductsPager? alsoPager,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<SearchProvider>.value(value: search),
    ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
    ),
    ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
    ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
    ChangeNotifierProvider<FavoriteBrandsProvider>.value(
      value: FakeFavoriteBrands(),
    ),
    ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
  ],
  child: pumpApp(
    Scaffold(
      body: SizedBox(
        height: 800,
        child: SearchResults(
          hasPrice: hasPrice,
          hasBrand: hasBrand,
          hasStock: hasStock,
          hasColor: hasColor,
          hasAnyFilter: hasAnyFilter,
          onPriceTap: onPriceTap ?? () {},
          onBrandTap: onBrandTap ?? () {},
          onStockTap: onStockTap ?? () {},
          onColorTap: onColorTap ?? () {},
          onResetTap: onResetTap ?? () {},
          alsoPager: alsoPager,
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('isLoading + пусто -> CircularProgressIndicator', (tester) async {
    await tester.pumpWidget(_wrap(_StubSearch(isLoadingValue: true)));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Ничего не найдено'), findsNothing);
  });

  testWidgets('пусто -> «Ничего не найдено» + подсказка', (tester) async {
    await tester.pumpWidget(_wrap(_StubSearch()));
    await tester.pump();

    expect(find.text('Ничего не найдено'), findsOneWidget);
    expect(find.text('Попробуйте изменить запрос'), findsOneWidget);
    expect(find.byIcon(Icons.search_off), findsOneWidget);
  });

  testWidgets('есть товары -> чипы + total + ProductCard', (tester) async {
    await tester.pumpWidget(
      _wrap(_StubSearch(productsValue: [_p(1), _p(2)], totalValue: 2)),
    );
    await tester.pump();

    expect(find.text('Цена'), findsOneWidget);
    expect(find.text('Бренд'), findsOneWidget);
    expect(find.text('Цвет'), findsOneWidget);
    expect(find.text('Наличие'), findsOneWidget);
    expect(find.text('2 товаров'), findsOneWidget);
    expect(find.text('Товар 1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('hasAnyFilter=true -> чип Сбросить', (tester) async {
    await tester.pumpWidget(
      _wrap(
        _StubSearch(productsValue: [_p(1)], totalValue: 1),
        hasAnyFilter: true,
      ),
    );
    await tester.pump();

    expect(find.text('Сбросить'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('hasAnyFilter=false -> нет Сбросить', (tester) async {
    await tester.pumpWidget(
      _wrap(_StubSearch(productsValue: [_p(1)], totalValue: 1)),
    );
    await tester.pump();

    expect(find.text('Сбросить'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('тапы по чипам -> колбэки', (tester) async {
    var price = 0;
    var brand = 0;
    var color = 0;
    var stock = 0;
    await tester.pumpWidget(
      _wrap(
        _StubSearch(productsValue: [_p(1)], totalValue: 1),
        onPriceTap: () => price++,
        onBrandTap: () => brand++,
        onColorTap: () => color++,
        onStockTap: () => stock++,
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Цена'));
    await tester.tap(find.text('Бренд'));
    await tester.tap(find.text('Цвет'));
    await tester.tap(find.text('Наличие'));
    await tester.pump();

    expect(price, 1);
    expect(brand, 1);
    expect(color, 1);
    expect(stock, 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('alsoPager с товарами -> «Смотрите также»', (tester) async {
    await tester.pumpWidget(
      _wrap(
        _StubSearch(productsValue: [_p(1)], totalValue: 1),
        alsoPager: _StubPager(productsValue: [_p(2)]),
      ),
    );
    await tester.pump();

    // Sliver ниже viewport — скроллим до блока
    await tester.scrollUntilVisible(
      find.text('Смотрите также'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();

    expect(find.text('Смотрите также'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
