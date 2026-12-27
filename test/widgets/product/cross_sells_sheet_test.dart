import 'dart:io';

import 'package:beauty_rosha/core/navigation.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/widgets/product/cross_sells_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/pump_app.dart';

class _TestCart extends CartProvider {
  final Map<int, int> qty = {};
  final List<Map<String, dynamic>> added = [];
  final List<int> removed = [];
  final List<(int, int)> updated = [];
  final List<bool> toggledAll = [];
  final List<int> toggledItems = [];
  bool syncCalled = false;

  @override
  int getQuantity(int productId) => qty[productId] ?? 0;

  @override
  void addItemFull(Map<String, dynamic> productData, int quantity) {
    added.add(Map<String, dynamic>.from(productData));
    final id = productData['product_id'] as int? ?? 0;
    qty[id] = (qty[id] ?? 0) + quantity;
    notifyListeners();
  }

  @override
  Future<void> updateQuantity(int productId, int newQty) async {
    updated.add((productId, newQty));
    qty[productId] = newQty;
    notifyListeners();
  }

  @override
  Future<void> removeItem(int productId) async {
    removed.add(productId);
    qty.remove(productId);
    notifyListeners();
  }

  @override
  Future<void> syncFromServer() async {
    syncCalled = true;
  }

  @override
  void toggleAll({required bool selectAll}) {
    toggledAll.add(selectAll);
  }

  @override
  void toggleItem(int productId) {
    toggledItems.add(productId);
  }
}

ProductCrossSell _item({
  int id = 1,
  String name = 'Крем',
  String slug = 'krem',
  double price = 1000,
  double? cardPrice = 900,
  int stock = 5,
  String? mainImage,
}) => ProductCrossSell(
  id: id,
  name: name,
  slug: slug,
  price: price,
  cardPrice: cardPrice,
  stock: stock,
  mainImage: mainImage ?? 'uploads/$id/main.webp',
);

Future<_TestCart> _openSheet(
  WidgetTester tester, {
  required List<ProductCrossSell> items,
  bool loggedIn = false,
  _TestCart? cart,
  void Function(String slug)? onTap,
  Map<int, int>? initialQty,
}) async {
  final c = cart ?? _TestCart();
  if (initialQty != null) {
    c.qty.addAll(initialQty);
  }
  final auth = FakeAuth(isLoggedIn: loggedIn);
  late BuildContext openCtx;
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<CartProvider>.value(value: c),
        ChangeNotifierProvider<CurrencyProvider>.value(
          value: FakeCurrency('RUB', 1),
        ),
      ],
      child: MaterialApp(
        navigatorKey: appNavigatorKey,
        theme: testTheme(),
        home: Scaffold(
          body: Builder(
            builder: (ctx) {
              openCtx = ctx;
              return Center(
                child: ElevatedButton(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: ctx,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      useRootNavigator: true,
                      builder: (_) => CrossSellsSheet(
                        crossSells: items,
                        onTap: onTap ?? (_) {},
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  expect(openCtx, isNotNull);
  return c;
}

void main() {
  HttpOverrides.global = FakeHttpOverrides();

  testWidgets('рендер: заголовок, товары, футер с ценой и кнопками', (
    tester,
  ) async {
    await _openSheet(
      tester,
      items: [
        _item(mainImage: 'https://cdn.example.com/1.jpg'),
        _item(
          id: 2,
          name: 'Маска',
          slug: 'mask',
          mainImage: 'uploads/2/main_detail.webp',
          cardPrice: null,
        ),
      ],
      onTap: (slug) => fail('onTap не должен вызываться: $slug'),
    );

    expect(find.text('Похожие товары'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.text('Купить сейчас'), findsOneWidget);
    expect(find.text('В корзину'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Похожие товары'), findsNothing);
  });

  testWidgets('выбор другого товара + закрытие -> onTap после задержки', (
    tester,
  ) async {
    final taps = <String>[];
    await _openSheet(
      tester,
      items: [
        _item(),
        _item(id: 2, slug: 'mask'),
      ],
      onTap: taps.add,
    );

    // Тап по второй карточке выбирает её (onTap ждёт таймаут double tap).
    await tester.tap(find.byType(ClipRRect).at(1));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    expect(taps, ['mask']);
  });

  testWidgets('двойной тап по товару -> закрывает и сразу onTap', (
    tester,
  ) async {
    final taps = <String>[];
    await _openSheet(
      tester,
      items: [
        _item(),
        _item(id: 2, slug: 'mask'),
      ],
      onTap: taps.add,
    );

    final card = find.byType(ClipRRect).at(1);
    await tester.tap(card);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(taps, ['mask']);
    expect(find.text('Похожие товары'), findsNothing);
  });

  testWidgets('«В корзину»: добавляет товар, снекбар, футер «В корзине»', (
    tester,
  ) async {
    final cart = await _openSheet(tester, items: [_item()]);

    await tester.tap(find.text('В корзину'));
    await tester.pump();

    expect(cart.added, hasLength(1));
    expect(cart.added.single['product_id'], 1);
    expect(cart.added.single['quantity'], 1);
    expect(find.text('Крем добавлен в корзину'), findsOneWidget);
    expect(find.text('В корзине ›'), findsOneWidget);
    expect(find.byIcon(Icons.remove), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    // Дать баннеру исчезнуть (таймер 3.6с), чтобы не оставалось pending timer.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('счётчик: минус уменьшает, при 1 -> removeItem, плюс добавляет', (
    tester,
  ) async {
    final cart = await _openSheet(
      tester,
      items: [_item(stock: 3)],
      initialQty: {1: 2},
    );

    expect(find.text('В корзине ›'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(cart.updated, [(1, 1)]);
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(cart.added, hasLength(1));
    expect(find.text('2'), findsOneWidget);

    // Минус с 2 до 1, затем минус с 1 -> removeItem.
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();

    expect(cart.removed, [1]);
    expect(find.text('Купить сейчас'), findsOneWidget);
    expect(find.text('В корзине ›'), findsNothing);
  });

  testWidgets('плюс не превышает остаток', (tester) async {
    final cart = await _openSheet(
      tester,
      items: [_item(stock: 1)],
      initialQty: {1: 1},
    );

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    expect(cart.added, isEmpty);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('нет в наличии: бейдж и без кнопок покупки', (tester) async {
    await _openSheet(tester, items: [_item(stock: 0, price: 500)]);

    expect(find.text('Нет в наличии'), findsOneWidget);
    expect(find.text('В корзину'), findsNothing);
    expect(find.text('Купить сейчас'), findsNothing);
    expect(find.text('Купить сейчас'), findsNothing);
  });

  testWidgets(
    '«Купить сейчас» гость -> закрывает шит и открывает LoginScreen',
    (tester) async {
      final cart = await _openSheet(tester, items: [_item()]);

      await tester.tap(find.text('Купить сейчас'));
      await tester.pumpAndSettle();

      expect(cart.added, isEmpty);
      expect(find.text('Похожие товары'), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets('«Купить сейчас» авторизован -> addItemFull, sync, toggleItem', (
    tester,
  ) async {
    final cart = await _openSheet(
      tester,
      items: [_item(id: 7, slug: 'tonik')],
      loggedIn: true,
    );

    await tester.tap(find.text('Купить сейчас'));
    await tester.pump();
    expect(cart.added, hasLength(1));
    expect(cart.added.single['product_id'], 7);

    // Закрытие шита (анимация ~200мс) раньше отложенного на 300мс
    // колбэка: к моменту sync/toggle контекст шита уже unmounted.
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();

    expect(find.text('Похожие товары'), findsNothing);
    expect(cart.syncCalled, isTrue);
    expect(cart.toggledAll, [false]);
    expect(cart.toggledItems, [7]);
  });
}
