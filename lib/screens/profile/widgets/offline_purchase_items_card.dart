import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/screens/profile/offline_purchases/offline_purchase_parsers.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Карточка списка товаров в деталях офлайн-покупки.
class OfflinePurchaseItemsCard extends StatelessWidget {
  /// Создаёт карточку товаров.
  const OfflinePurchaseItemsCard({
    required this.items,
    required this.onProductTap,
    super.key,
  });

  /// Товары чека.
  final List<Map<String, dynamic>> items;

  /// Открывает карточку товара по slug.
  final void Function(String slug) onProductTap;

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
          ...items.map((item) {
            final itemTotal =
                parseOfflinePurchaseDouble(item['price']) *
                parseOfflinePurchaseDouble(item['quantity']);
            final imageRaw =
                item['main_image_card'] ?? item['main_image'] ?? '';
            final image = imageRaw.toString().replaceAll(
              'main.webp',
              'main_card.webp',
            );
            final slug = asString(item['slug']) ?? '';
            return Container(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: context.colors.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (image.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        if (slug.isNotEmpty) {
                          onProductTap(slug);
                        }
                      },
                      child: ImageLoader(
                        imageUrl: image,
                        width: 64,
                        height: 86,
                        borderRadius: 10,
                      ),
                    ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          asString(item['name']) ?? '',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        context.formatPrice(
                          itemTotal,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: context.colors.brand,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item['quantity']} шт.',
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
