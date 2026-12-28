// lib/widgets/product/product_detail_app_bar.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Верхняя панель экрана товара (назад, название/цена, избранное, поделиться).
class ProductDetailAppBar extends StatelessWidget {
  /// Создаёт верхнюю панель.
  const ProductDetailAppBar({
    required this.headerOpacity,
    required this.product,
    required this.inWishlist,
    required this.onBack,
    required this.onToggleWishlist,
    required this.onShare,
    super.key,
  });

  /// Прозрачность шапки (0 — прозрачная, 1 — залита цветом бренда).
  final double headerOpacity;

  /// Товар (null — ещё не загружен).
  final ProductDetail? product;

  /// Товар в избранном.
  final bool inWishlist;

  /// Колбэк «назад».
  final VoidCallback onBack;

  /// Колбэк переключения избранного.
  final VoidCallback onToggleWishlist;

  /// Колбэк «поделиться».
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final isTransparent = headerOpacity < 0.5;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final product = this.product;

    return Container(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      decoration: BoxDecoration(
        color: context.colors.brand.withValues(alpha: headerOpacity),
      ),
      child: SizedBox(
        height: 44,
        child: Stack(
          children: [
            Positioned(
              left: 8,
              top: 4,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isTransparent
                      ? Colors.black.withValues(alpha: 0.3)
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    color: isTransparent
                        ? (isDark ? Colors.white : Colors.black87)
                        : Colors.white,
                    size: 20,
                  ),
                  onPressed: onBack,
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shape: const CircleBorder(),
                    minimumSize: const Size(36, 36),
                    padding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
            if (product != null)
              Positioned(
                left: 48,
                right: 96,
                top: 0,
                bottom: 0,
                child: Opacity(
                  opacity: headerOpacity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      context.formatPrice(
                        product.priceDisplay?.primaryPrice ??
                            (product.hasSale
                                ? product.salePrice!
                                : (product.cardPrice ?? product.price)),
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              right: 8,
              top: 4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: isTransparent
                          ? Colors.black.withValues(alpha: 0.3)
                          : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(
                        inWishlist ? Icons.favorite : Icons.favorite_border,
                        color: isTransparent && inWishlist
                            ? context.colors.brand
                            : (isTransparent
                                  ? (isDark ? Colors.white : Colors.black87)
                                  : Colors.white),
                        size: 18,
                      ),
                      onPressed: onToggleWishlist,
                      padding: EdgeInsets.zero,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: const CircleBorder(),
                        minimumSize: const Size(36, 36),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isTransparent
                          ? Colors.black.withValues(alpha: 0.3)
                          : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: SvgPicture.asset(
                        'assets/icons/share.svg',
                        width: 18,
                        height: 18,
                        colorFilter: ColorFilter.mode(
                          isTransparent
                              ? (isDark ? Colors.white : Colors.black87)
                              : Colors.white,
                          BlendMode.srcIn,
                        ),
                      ),
                      onPressed: onShare,
                      padding: EdgeInsets.zero,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shape: const CircleBorder(),
                        minimumSize: const Size(36, 36),
                        padding: EdgeInsets.zero,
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
