/// Позиция корзины (`product_id`, `quantity`).
class CartItem {
  /// Создаёт позицию.
  CartItem({required this.productId, this.quantity = 1});

  /// ID товара.
  final int productId;

  /// Количество.
  int quantity;
}
