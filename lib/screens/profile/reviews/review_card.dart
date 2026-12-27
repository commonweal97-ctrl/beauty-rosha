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

/// Карточка отзыва покупателя (товар, статус, оценка, бонусы, «Править»).
class ReviewCard extends StatelessWidget {
  /// Создаёт карточку.
  const ReviewCard({required this.review, required this.onEdit, super.key});

  /// Данные отзыва (ответ API).
  final Map<String, dynamic> review;

  /// Колбэк после редактирования (перезагрузка списка).
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final brand = asString(review['brand']) ?? 'Без бренда';
    final name = asString(review['name']) ?? '';
    final date = asString(review['created_at']) ?? '';
    final rating = asInt(review['rating']) ?? 0;
    final image =
        asString(review['main_image_card']) ?? asString(review['main_image']);
    final slug =
        asString(review['product_slug']) ?? asString(review['slug']) ?? '';
    final bonusAmount = asInt(review['bonus_amount']) ?? 0;
    final reviewId = asInt(review['id']) ?? 0;
    final status = asString(review['status']) ?? 'pending';

    final priceValue = asDouble(review['price']) ?? 0;
    final price = priceValue;

    String statusText;
    Color statusColor;
    switch (status) {
      case 'approved':
        statusText = 'Опубликован';
        statusColor = context.colors.successText;
      case 'pending':
        statusText = 'На проверке';
        statusColor = context.colors.warningText;
      case 'rejected':
        statusText = 'Нарушает правила';
        statusColor = context.colors.errorText;
      default:
        statusText = 'На проверке';
        statusColor = context.colors.warningText;
    }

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
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (bonusAmount > 0) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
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
                                  const BonusLogoIcon(),
                                  const SizedBox(width: 3),
                                  Text(
                                    '+$bonusAmount',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: context.colors.brand,
                                      height: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          GestureDetector(
                            onTap: () {
                              // SSOT: бонусы с сервера (to_rate: max_bonus/comment_bonus/
                              // photo_bonus/video_bonus) — Flutter не считает price*0.05.
                              final editItem = <String, dynamic>{
                                ...review,
                                'id': asInt(review['product_id']) ?? 0,
                                'name': asString(review['name']) ?? '',
                                'brand':
                                    asString(review['brand']) ?? 'Без бренда',
                                'main_image':
                                    asString(review['main_image']) ?? '',
                                'order_date':
                                    asString(review['created_at']) ?? '',
                                'price': price,
                                'max_bonus': asInt(review['max_bonus']) ?? 0,
                                'review_id': reviewId,
                                'existing_rating': rating,
                                'existing_text': asString(review['text']) ?? '',
                                'existing_pros': asString(review['pros']) ?? '',
                                'existing_cons': asString(review['cons']) ?? '',
                                'existing_photos':
                                    asList<String>(review['images']) ?? [],
                                'existing_video': asString(review['video']),
                                'is_edit': true,
                                'comment_bonus':
                                    asInt(review['comment_bonus']) ?? 0,
                                'photo_bonus':
                                    asInt(review['photo_bonus']) ?? 0,
                                'video_bonus':
                                    asInt(review['video_bonus']) ?? 0,
                              };

                              RateProductSheet.show(context, editItem, onEdit);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: context.colors.surfaceAlt,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: context.colors.border,
                                ),
                              ),
                              child: Text(
                                'Править',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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
                    date.length >= 10 ? date.substring(0, 10) : date,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      ...List.generate(
                        5,
                        (i) => Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: Icon(
                            Icons.star,
                            size: 28,
                            color: i < rating
                                ? context.colors.warning
                                : context.colors.border,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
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
