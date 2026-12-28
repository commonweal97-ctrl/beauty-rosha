// lib/widgets/product/product_features_chips.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product_feature.dart';
import 'package:material_ui/material_ui.dart';

/// Чипы AI-фич товара (SSOT-виджет, как web .product-features).
class ProductFeaturesChips extends StatelessWidget {
  /// Создаёт [ProductFeaturesChips].
  const ProductFeaturesChips({
    required this.features,
    required this.onTap,
    super.key,
  });

  /// Список фич (с сервера).
  final List<ProductFeature> features;

  /// Клик по чипу.
  final void Function(ProductFeature feature) onTap;

  @override
  Widget build(BuildContext context) {
    if (features.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final f in features)
          GestureDetector(
            onTap: () => onTap(f),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 12,
                    color: context.colors.brand,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    f.text,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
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
