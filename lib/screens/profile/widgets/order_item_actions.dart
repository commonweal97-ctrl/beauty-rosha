// lib/screens/profile/widgets/order_item_actions.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/rate_product_sheet.dart';
import 'package:material_ui/material_ui.dart';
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
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Оценено',
                style: TextStyle(
                  fontSize: 13,
                  color: context.colors.textMuted,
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
                  color: context.colors.brandLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '★ Оценить',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.brand,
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
                  ? context.colors.surfaceAlt
                  : context.colors.brand,
              borderRadius: BorderRadius.circular(10),
              border: isUnavailable
                  ? Border.all(color: context.colors.border)
                  : null,
            ),
            child: Text(
              'В корзину',
              style: TextStyle(
                fontSize: 13,
                color: isUnavailable
                    ? context.colors.textMuted
                    : context.colors.onBrand,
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
