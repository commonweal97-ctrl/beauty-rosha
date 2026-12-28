import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/widgets/product/product_info/product_info_helpers.dart';
import 'package:material_ui/material_ui.dart';

/// Ряд «рейтинг + вопросы» в блоке информации о товаре.
class ProductInfoSummaryRow extends StatelessWidget {
  /// Создаёт ряд рейтинга и вопросов.
  const ProductInfoSummaryRow({
    required this.product,
    required this.reviewPhotos,
    required this.onReviewsTap,
    required this.onQuestionsTap,
    super.key,
  });

  /// Товар (детали).
  final ProductDetail product;

  /// Фото из отзывов (превью).
  final List<String> reviewPhotos;

  /// Тап «Отзывы».
  final VoidCallback? onReviewsTap;

  /// Тап «Вопросы».
  final VoidCallback? onQuestionsTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: onReviewsTap,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.star,
                            color: context.colors.warning,
                            size: 28,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            product.averageRating > 0
                                ? product.averageRating.toStringAsFixed(1)
                                : '—',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: context.colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${product.reviewCount} '
                        '${pluralProductReviews(product.reviewCount)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: context.colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (reviewPhotos.isNotEmpty)
                    SizedBox(
                      width: 70,
                      height: 70,
                      child: Stack(
                        children: reviewPhotos
                            .take(3)
                            .toList()
                            .asMap()
                            .entries
                            .map((entry) {
                              final i = entry.key;
                              final photo = entry.value;
                              return Positioned(
                                left: i * 10.0,
                                child: Transform.rotate(
                                  angle: i == 0
                                      ? -0.08
                                      : (i == 1 ? 0.05 : -0.03),
                                  child: Container(
                                    width: 56,
                                    height: 70,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.1,
                                          ),
                                          blurRadius: 3,
                                        ),
                                      ],
                                      image: DecorationImage(
                                        image: NetworkImage(
                                          productInfoImageUrl(photo),
                                        ),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            })
                            .toList(),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onQuestionsTap,
          child: Container(
            width: 90,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: context.colors.textDisabled),
                      ),
                      child: Center(
                        child: Text(
                          '?',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${product.questionCount}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  pluralProductQuestions(product.questionCount),
                  style: TextStyle(
                    fontSize: 11,
                    color: context.colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
