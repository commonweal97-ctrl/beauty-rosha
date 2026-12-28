import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/widgets/product/product_info/product_info_helpers.dart';
import 'package:material_ui/material_ui.dart';

/// Карточка-превью отзыва в горизонтальной ленте блока информации.
class ProductReviewPreviewCard extends StatelessWidget {
  /// Создаёт карточку отзыва.
  const ProductReviewPreviewCard({
    required this.review,
    required this.isExpanded,
    required this.onTap,
    required this.onReviewsTap,
    super.key,
  });

  /// Отзыв.
  final ProductReview review;

  /// Развёрнут ли отзыв.
  final bool isExpanded;

  /// Тап по карточке (свернуть/развернуть).
  final VoidCallback onTap;

  /// Переход к полному списку отзывов.
  final VoidCallback? onReviewsTap;

  @override
  Widget build(BuildContext context) {
    final preview = reviewPreviewText(review);
    final maxLines = isExpanded ? 5 : 3;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          review.firstName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ),
                      if (review.isPinned) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.push_pin,
                          size: 13,
                          color: context.colors.textMuted,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Закреплён',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: context.colors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: List.generate(
                    5,
                    (i) => Text(
                      i < review.rating ? '★' : '☆',
                      style: TextStyle(
                        fontSize: 13,
                        color: i < review.rating
                            ? context.colors.warning
                            : context.colors.border,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (preview.isNotEmpty) ...[
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  final textStyle = TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textPrimary.withValues(alpha: 0.88),
                    height: 1.38,
                  );
                  final span = TextSpan(text: preview, style: textStyle);
                  final tp = TextPainter(
                    text: span,
                    maxLines: maxLines,
                    textDirection: TextDirection.ltr,
                  )..layout(maxWidth: constraints.maxWidth);

                  final hasMore = tp.didExceedMaxLines;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        preview,
                        maxLines: maxLines,
                        overflow: TextOverflow.ellipsis,
                        style: textStyle,
                      ),
                      if (!isExpanded && hasMore)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'ещё',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: context.colors.brand,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
            if (isExpanded) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => onReviewsTap?.call(),
                child: Text(
                  'Перейти к отзывам',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.colors.brand,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
