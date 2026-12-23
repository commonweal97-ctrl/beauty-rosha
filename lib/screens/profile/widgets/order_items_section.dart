import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/product_price_display.dart';
import 'package:beauty_rosha/screens/profile/widgets/free_badge.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_item_actions.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_price_text.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Секция «Товары в заказе» (список позиций).
class OrderItemsSection extends StatelessWidget {
  /// Создаёт секцию.
  const OrderItemsSection({
    required this.items,
    required this.orderStatus,
    required this.onProductTap,
    required this.onLoadDetail,
    super.key,
  });

  /// Позиции заказа.
  final List<Map<String, dynamic>> items;

  /// Статус заказа.
  final String orderStatus;

  /// Тап по товару (slug).
  final void Function(String slug) onProductTap;

  /// Обновить детали заказа (колбэк).
  final VoidCallback onLoadDetail;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: context.colors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 8),
            child: Text(
              'Товары',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.colors.textPrimary,
                letterSpacing: 0.5,
              ),
            ),
          ),
          ...items.where((item) => item['name'] != null).map((item) {
            final price = asDouble(item['price']) ?? 0;
            const strikeThrough = TextDecoration.lineThrough;

            final priceDisplayJson = item['price_display'];
            final actualPrice = priceDisplayJson is Map<String, dynamic>
                ? ProductPriceDisplay.fromJson(priceDisplayJson).primaryPrice
                : 0.0;

            final qty = asInt(item['quantity']) ?? 0;
            final freeQty = asInt(item['free_quantity']) ?? 0;
            final isFree = freeQty > 0 || price == 0.0;
            final imageRaw =
                item['main_image_detail'] ??
                item['main_image_card'] ??
                item['main_image'] ??
                '';
            final image = imageRaw.toString().replaceAll(
              'main.webp',
              'main_card.webp',
            );
            final slug = asString(item['slug']) ?? '';
            final displayPrice = isFree ? 0.0 : actualPrice * qty;
            final stock = asInt(item['stock']) ?? 0;
            final isUnavailable =
                !(item['is_active'] == true ||
                    item['is_active'] == 1 ||
                    item['is_active'] == null) ||
                stock <= 0;

            return InkWell(
              onTap: slug.isNotEmpty ? () => onProductTap(slug) : null,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: context.colors.border)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ImageLoader(
                      imageUrl: image,
                      width: 80,
                      height: 106,
                      borderRadius: 12,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  asString(item['name']) ?? '',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: context.colors.textPrimary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isFree) const FreeBadge(),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              if (isFree)
                                Text(
                                  'Бесплатно',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.successText,
                                  ),
                                )
                              else
                                OrderPriceText(
                                  price: displayPrice,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: context.colors.brand,
                                ),
                              if (!isFree && actualPrice < price) ...[
                                const SizedBox(width: 8),
                                OrderPriceText(
                                  price: price * qty,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: context.colors.textMuted,
                                  decoration: strikeThrough,
                                ),
                                Text(
                                  '',
                                  style: TextStyle(
                                    fontSize: 0,
                                    color: context.colors.textMuted,
                                    decoration: strikeThrough,
                                    decorationColor: context.colors.textMuted,
                                  ),
                                ),
                              ],
                              const SizedBox(width: 12),
                              Text(
                                '$qty шт.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.colors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          OrderItemActions(
                            item: item,
                            orderStatus: orderStatus,
                            slug: slug,
                            actualPrice: actualPrice,
                            image: image,
                            stock: stock,
                            isUnavailable: isUnavailable,
                            onLoadDetail: onLoadDetail,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
