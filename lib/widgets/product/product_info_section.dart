// lib/widgets/product/product_info_section.dart
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/widgets/product/product_delivery_estimate.dart';
import 'package:beauty_rosha/widgets/product/product_info/product_info_about_card.dart';
import 'package:beauty_rosha/widgets/product/product_info/product_info_helpers.dart';
import 'package:beauty_rosha/widgets/product/product_info/product_info_summary_row.dart';
import 'package:beauty_rosha/widgets/product/product_info/product_review_preview_card.dart';
import 'package:material_ui/material_ui.dart';

/// Блок информации о товаре (описание, бренд, отзывы, доставка).
class ProductInfoSection extends StatefulWidget {
  /// Создаёт [ProductInfoSection].
  const ProductInfoSection({
    required this.product,
    required this.onAboutTap,
    super.key,
    this.onBrandTap,
    this.reviewPhotos = const [],
    this.onReviewsTap,
    this.onQuestionsTap,
    this.delivery,
  });

  /// Товар (детали).
  final ProductDetail product;

  /// Тап «О товаре» (описание).
  final VoidCallback onAboutTap;

  /// Тап по бренду (переход в каталог бренда).
  final VoidCallback? onBrandTap;

  /// Фото из отзывов (превью).
  final List<String> reviewPhotos;

  /// Тап «Отзывы».
  final VoidCallback? onReviewsTap;

  /// Тап «Вопросы».
  final VoidCallback? onQuestionsTap;

  /// Оценка доставки (сроки/стоимость).
  final DeliveryEstimate? delivery;

  @override
  State<ProductInfoSection> createState() => _ProductInfoSectionState();
}

class _ProductInfoSectionState extends State<ProductInfoSection> {
  final Set<int> _expandedReviewIds = {};

  void _onReviewTap(ProductReview review) {
    final preview = reviewPreviewText(review);
    if (preview.isEmpty) {
      widget.onReviewsTap?.call();
      return;
    }
    setState(() {
      if (_expandedReviewIds.contains(review.id)) {
        _expandedReviewIds.remove(review.id);
      } else {
        _expandedReviewIds.add(review.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final delivery = widget.delivery;
    final reviewPhotos = widget.reviewPhotos;
    final onReviewsTap = widget.onReviewsTap;
    final onQuestionsTap = widget.onQuestionsTap;
    final onBrandTap = widget.onBrandTap;
    final onAboutTap = widget.onAboutTap;
    return Column(
      children: [
        const SizedBox(height: 8),

        // Блок рейтинга и вопросов — от края до края
        ProductInfoSummaryRow(
          product: product,
          reviewPhotos: reviewPhotos,
          onReviewsTap: onReviewsTap,
          onQuestionsTap: onQuestionsTap,
        ),

        const SizedBox(height: 8),

        // Отзывы
        if (product.reviews.isNotEmpty)
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: 132,
                maxHeight: _expandedReviewIds.isNotEmpty ? 236 : 134,
              ),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero,
                itemCount: product.reviews.length,
                itemBuilder: (context, index) {
                  final review = product.reviews[index];
                  final isLast = index == product.reviews.length - 1;
                  return Padding(
                    padding: EdgeInsets.only(right: isLast ? 0 : 8),
                    child: ProductReviewPreviewCard(
                      review: review,
                      isExpanded: _expandedReviewIds.contains(review.id),
                      onTap: () => _onReviewTap(review),
                      onReviewsTap: widget.onReviewsTap,
                    ),
                  );
                },
              ),
            ),
          ),

        if (product.reviews.isNotEmpty) const SizedBox(height: 8),

        // Доставка
        if (delivery != null) ProductDeliveryEstimate(delivery: delivery),

        if (delivery != null) const SizedBox(height: 8),

        // Бренд + название + описание
        ProductInfoAboutCard(
          product: product,
          onAboutTap: onAboutTap,
          onBrandTap: onBrandTap,
        ),
      ],
    );
  }
}
