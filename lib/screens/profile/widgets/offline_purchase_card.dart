import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/plural.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/screens/profile/offline_purchases/offline_purchase_parsers.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Карточка офлайн-покупки (чека) в списке.
class OfflinePurchaseCard extends StatelessWidget {
  /// Создаёт карточку чека.
  const OfflinePurchaseCard({
    required this.purchase,
    required this.onTap,
    super.key,
  });

  /// Данные покупки.
  final Map<String, dynamic> purchase;

  /// Открывает детали покупки.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final items = parseOfflinePurchaseItems(purchase['items']);
    final itemCount = items.length;
    final images = offlinePurchaseImages(items);
    final shopName = asString(purchase['shop_name']) ?? 'Магазин';
    final total = parseOfflinePurchaseDouble(purchase['total']);
    final date = asString(purchase['purchase_date']) ?? '';
    final formattedDate = formatOfflinePurchaseDate(date);
    final checkId = asString(purchase['check_id']) ?? '';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: context.colors.brandLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.shopping_cart_outlined,
                color: context.colors.brand,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Чек №$checkId',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: context.colors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$formattedDate · $itemCount '
                    '${itemsWord(itemCount)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (images.isNotEmpty)
              SizedBox(
                width: 60,
                height: 78,
                child: Stack(
                  children: images.asMap().entries.map((entry) {
                    final i = entry.key;
                    final img = entry.value;
                    final isSingle = images.length == 1;
                    return Positioned(
                      left: isSingle ? 5.0 : (i == 0 ? 0.0 : null),
                      right: isSingle ? 5.0 : (i == 1 ? 0.0 : null),
                      top: isSingle ? 5.0 : (i == 0 ? 5.0 : 0.0),
                      child: Transform.rotate(
                        angle: isSingle ? 0 : (i == 0 ? -0.09 : 0.10),
                        child: Container(
                          width: 50,
                          height: 68,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: context.colors.surfaceAlt,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: i == 1 ? 0.12 : 0.08,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ImageLoader(
                            imageUrl: img,
                            width: 50,
                            height: 68,
                            borderRadius: 8,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                context.formatPrice(
                  total,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: context.colors.brand,
                ),
                const SizedBox(height: 2),
                Text(
                  shopName,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
