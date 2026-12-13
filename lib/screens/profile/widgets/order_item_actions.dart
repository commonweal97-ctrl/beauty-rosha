// lib/screens/profile/widgets/order_item_actions.dart
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/rate_product_sheet.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Кнопки действий в карточке товара заказа: «Оценить» / «В корзину».
class OrderItemActions extends StatelessWidget {
  /// Создаёт кнопки.
  const OrderItemActions({
    required this.item,
    required this.orderStatus,
    required this.slug,
    required this.actualPrice,
    required this.image,
    required this.stock,
    required this.isUnavailable,
    required this.onLoadDetail,
    super.key,
  });

  /// Товар (JSON из заказа).
  final Map<String, dynamic> item;

  /// Статус заказа.
  final String orderStatus;

  /// Slug товара.
  final String slug;

  /// Актуальная цена.
  final double actualPrice;

  /// URL изображения.
  final String image;

  /// Остаток.
  final int stock;

  /// Недоступен ли товар.
  final bool isUnavailable;

  /// Колбэк обновления деталей заказа.
  final VoidCallback onLoadDetail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (orderStatus == 'completed')
          if (item['is_reviewed'] == true)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F0F5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Оценено',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF999999),
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            GestureDetector(
              onTap: () => RateProductSheet.show(context, item, onLoadDetail),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDF2F5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  '★ Оценить',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFFDD1847),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: isUnavailable ? null : () => _onAddToCartPressed(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isUnavailable
                  ? const Color(0xFFE0E0E0)
                  : const Color(0xFFDD1847),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'В корзину',
              style: TextStyle(
                fontSize: 13,
                color: isUnavailable ? const Color(0xFF999999) : Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _onAddToCartPressed(BuildContext context) {
    final cart = context.read<CartProvider>();
    final currentInCart = cart.getQuantity(item['product_id'] as int);
    final maxCanAdd = stock - currentInCart;
    if (maxCanAdd <= 0) {
      showAppleSnackBar(
        context,
        'Больше нельзя добавить',
        type: SnackType.error,
      );
      return;
    }
    cart.addItemFull({
      'product_id': item['product_id'],
      'quantity': 1,
      'name': item['name'] ?? '',
      'slug': slug,
      'price': actualPrice,
      'sale_price': item['sale_price'],
      'card_price': item['card_price'],
      'main_image': image,
      'stock': stock,
      'brand': item['brand'] ?? '',
      'category_id': null,
      'unavailable': false,
    }, 1);
    showAppleSnackBar(context, 'Добавлено в корзину', type: SnackType.error);
  }
}
