import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/widgets/product/product_info/product_info_helpers.dart';
import 'package:material_ui/material_ui.dart';

/// Карточка «бренд + название + краткое описание» в блоке информации.
class ProductInfoAboutCard extends StatelessWidget {
  /// Создаёт карточку о товаре.
  const ProductInfoAboutCard({
    required this.product,
    required this.onAboutTap,
    super.key,
    this.onBrandTap,
  });

  /// Товар (детали).
  final ProductDetail product;

  /// Тап «О товаре» (описание).
  final VoidCallback onAboutTap;

  /// Тап по бренду (переход в каталог бренда).
  final VoidCallback? onBrandTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (product.brand != null)
            GestureDetector(
              onTap: onBrandTap,
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  product.brand!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
          Text(
            product.name,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1.3,
              color: context.colors.textPrimary,
            ),
          ),
          if (product.description != null &&
              product.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              product.description!.replaceAll(RegExp('<[^>]+>'), '').length >
                      120
                  ? (shortHtmlDescription(product.description) ?? '')
                  : product.description!.replaceAll(RegExp('<[^>]+>'), ''),
              style: TextStyle(
                fontSize: 14,
                color: context.colors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: onAboutTap,
              child: Text(
                'О товаре',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.colors.brand,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
