import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/image_cache.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/widgets/rate_product/rate_product_helpers.dart';
import 'package:material_ui/material_ui.dart';

/// Шапка шторки оценки товара с информацией о товаре.
class RateProductHeader extends StatelessWidget {
  /// Создаёт шапку.
  const RateProductHeader({
    required this.item,
    required this.isEdit,
    super.key,
  });

  /// Данные покупки.
  final Map<String, dynamic> item;

  /// Режим редактирования отзыва.
  final bool isEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(bottom: BorderSide(color: context.colors.border)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AppCachedImage(
              imageUrl: rateProductImageUrl(item['main_image'] as String?),
              width: 52,
              height: 70,
              memCacheWidth: imageCacheSize(context, size: 80),
              memCacheHeight: imageCacheSize(context, size: 110),
              fit: BoxFit.cover,
              placeholder: (_, _) =>
                  Container(color: context.colors.surfaceAlt),
              errorWidget: (_, _, _) =>
                  Container(color: context.colors.surfaceAlt),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  asString(item['brand']) ?? 'Без бренда',
                  style: TextStyle(
                    fontSize: 14,
                    color: context.colors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  asString(item['name']) ?? '',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isEdit
                      ? 'Редактирование отзыва'
                      : rateProductReceivedText(item['order_date']),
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
  }
}
