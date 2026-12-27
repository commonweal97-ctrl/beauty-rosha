import 'dart:async';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/widgets/bonus_logo_icon.dart';
import 'package:beauty_rosha/widgets/rate_product_sheet.dart';
import 'package:material_ui/material_ui.dart';

String _imageUrl(String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('http')) return url;
  return '${ApiConfig.baseUrl}/$url';
}

String _receivedText(String date) {
  if (date.length >= 10) {
    return 'Получен: ${date.substring(0, 10)}';
  }
  return 'Получен: Офлайн-покупка';
}

/// Карточка товара, который ещё нужно оценить (звёзды, бонусы).
class ToRateCard extends StatelessWidget {
  /// Создаёт карточку.
  const ToRateCard({required this.item, required this.onRated, super.key});

  /// Данные товара (ответ API).
  final Map<String, dynamic> item;

  /// Колбэк после оценки (перезагрузка списка).
  final Future<void> Function() onRated;

  @override
  Widget build(BuildContext context) {
    final brand = asString(item['brand']) ?? 'Без бренда';
    final name = asString(item['name']) ?? '';
    final date = asString(item['order_date']) ?? '';
    final image =
        asString(item['main_image_card']) ?? asString(item['main_image']);
    final slug = asString(item['product_slug']) ?? asString(item['slug']) ?? '';

    final maxBonus = asInt(item['max_bonus']) ?? 0;
    final commentBonus = asInt(item['comment_bonus']) ?? 0;
    final photoBonus = asInt(item['photo_bonus']) ?? 0;
    final videoBonus = asInt(item['video_bonus']) ?? 0;

    final itemWithBonuses = <String, dynamic>{
      ...item,
      'comment_bonus': commentBonus,
      'photo_bonus': photoBonus,
      'video_bonus': videoBonus,
    };

    return GestureDetector(
      onTap: slug.isNotEmpty
          ? () {
              MainShell.push<void>(context, ProductDetailScreen(slug: slug));
            }
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.colors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 96,
                height: 128,
                child: image != null
                    ? AppCachedImage(
                        imageUrl: _imageUrl(image),
                        fit: BoxFit.cover,
                        placeholder: (_, _) =>
                            Container(color: context.colors.surfaceAlt),
                        errorWidget: (_, _, _) =>
                            Container(color: context.colors.surfaceAlt),
                      )
                    : Container(color: context.colors.surfaceAlt),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          brand,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (maxBonus > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.brandLight,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: context.colors.brand.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const BonusLogoIcon(size: 32),
                              const SizedBox(width: 6),
                              Text(
                                '$maxBonus',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: context.colors.brand,
                                  height: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _receivedText(date),
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () async {
                      final result = await RateProductSheet.show(
                        context,
                        itemWithBonuses,
                        onRated,
                      );
                      if (result ?? false) {
                        unawaited(onRated());
                      }
                    },
                    child: Row(
                      children: List.generate(
                        5,
                        (i) => Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.star,
                            size: 32,
                            color: context.colors.border,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
