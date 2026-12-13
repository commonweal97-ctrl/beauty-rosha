// lib/core/cart_cleanup.dart
import 'package:beauty_rosha/providers/cart_provider.dart';

/// Bug-2: очистка корзины после успешной оплаты.
/// Чистит ВСЮ корзину (не только checkedIds) — регресс-тест в cart_cleanup_test.dart.
/// Вынесено из CheckoutButton._completeOrderNavigation для тестируемости.
Future<void> clearCartAfterPayment(CartProvider cart) async {
  final allIds = cart.items.keys.toList();
  if (allIds.isNotEmpty) {
    await cart.removeMultiple(allIds);
  }
}
