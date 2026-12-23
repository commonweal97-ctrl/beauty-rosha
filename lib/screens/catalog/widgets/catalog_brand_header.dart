import 'dart:math';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Brand header card: logo + name + items count + favorite toggle.
///
/// Pure UI: favorite state/loading passed via params, toggle via callback.
class CatalogBrandHeader extends StatelessWidget {
  /// Creates a [CatalogBrandHeader].
  const CatalogBrandHeader({
    required this.brandName,
    required this.total,
    required this.brandId,
    required this.isFavorite,
    required this.isLoadingFav,
    required this.brandLogo,
    required this.onToggleFav,
    required this.pluralItems,
    super.key,
  });

  /// Brand display name.
  final String brandName;

  /// Total products for the brand.
  final int total;

  /// Brand id (null = unknown).
  final int? brandId;

  /// Is this brand in favorites.
  final bool isFavorite;

  /// Is the favorite toggle loading.
  final bool isLoadingFav;

  /// Brand logo URL (may be empty).
  final String? brandLogo;

  /// Toggle favorite callback.
  final VoidCallback onToggleFav;

  /// Plural label for items count.
  final String Function(int) pluralItems;

  Widget _buildLogo(BuildContext context) {
    final logo = brandLogo;
    if (logo != null && logo.isNotEmpty) {
      return ImageLoader(
        imageUrl: logo,
        width: 42,
        height: 42,
        borderRadius: 8,
        errorIcon: Icons.business,
        errorIconSize: 16,
      );
    }
    return Center(
      child: Text(
        brandName.isNotEmpty
            ? brandName.substring(0, min(2, brandName.length)).toUpperCase()
            : '?',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: context.colors.textMuted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: context.colors.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: _buildLogo(context),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  brandName,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textPrimary,
                  ),
                ),
                Text(
                  '$total ${pluralItems(total)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (brandId != null)
            GestureDetector(
              onTap: onToggleFav,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isFavorite
                      ? context.colors.brandLight
                      : context.colors.surfaceAlt,
                  shape: BoxShape.circle,
                ),
                child: isLoadingFav
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.colors.brand,
                        ),
                      )
                    : Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        size: 18,
                        color: isFavorite
                            ? context.colors.brand
                            : context.colors.textDisabled,
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
