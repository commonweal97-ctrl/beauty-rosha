// test/core/cart_cleanup_test.dart
import 'package:beauty_rosha/core/cart_cleanup.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Result<Map<String, dynamic>> _ok() => const Result.success(<String, dynamic>{});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });

  CartProvider makeProvider({
    Future<Result<Map<String, dynamic>>> Function(List<int>)? multi,
  }) {
    return CartProvider(
      addToCartFn: (_, {quantity = 1}) async => _ok(),
      updateQuantityFn: (_, _) async => _ok(),
      removeFromCartFn: (_) async => _ok(),
      removeMultipleFn: multi ?? (_) async => _ok(),
    );
  }

  Map<String, dynamic> product(int id, {int stock = 10, num price = 100}) => {
    'product_id': id,
    'stock': stock,
    'price': price,
    'name': 'Product $id',
  };

  test('1. clearCartAfterPayment: пустая корзина → seam НЕ вызван', () async {
    final calls = <List<int>>[];
    final cart = makeProvider(
      multi: (ids) async {
        calls.add(ids);
        return _ok();
      },
    );
    await clearCartAfterPayment(cart);
    expect(calls, isEmpty);
    expect(cart.items, isEmpty);
  });

  test(
    '2. clearCartAfterPayment: 2 товара, checked={2} → ВСЕ удалены (Bug-2)',
    () async {
      final calls = <List<int>>[];
      final cart = makeProvider(
        multi: (ids) async {
          calls.add(List<int>.from(ids));
          return _ok();
        },
      );
      cart.addItemFull(product(1), 1);
      cart.addItemFull(product(2), 1);
      cart.toggleItem(1); // {1, 2} → {2} (1 снят)
      expect(cart.checkedIds, {2});
      expect(cart.items.length, 2);

      await clearCartAfterPayment(cart);
      expect(cart.items, isEmpty);
      expect(cart.totalCount, 0);
      expect(calls.length, 1);
      expect(calls.first.toSet(), {1, 2}); // Bug-2: seam получил ОБА
    },
  );

  test('3. clearCartAfterPayment: seam получает ВСЕ id (1, 2)', () async {
    final calls = <List<int>>[];
    final cart = makeProvider(
      multi: (ids) async {
        calls.add(List<int>.from(ids));
        return _ok();
      },
    );
    cart.addItemFull(product(1), 1);
    cart.addItemFull(product(2), 1);
    await clearCartAfterPayment(cart);
    expect(calls.length, 1);
    expect(calls.first.toSet(), {1, 2});
  });
}
