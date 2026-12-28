// lib/widgets/product_card_media.dart
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/color_utils.dart';
import 'package:beauty_rosha/core/video_focus_controller.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/rateable_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/widgets/product_card_painters.dart';
import 'package:beauty_rosha/widgets/product_card_rate_overlay.dart';
import 'package:beauty_rosha/widgets/product_card_video_slide.dart';
import 'package:beauty_rosha/widgets/rate_product_sheet.dart';
import 'package:beauty_rosha/widgets/skeletons/skeleton_box.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Медиа-блок карточки товара: галерея, видео, оверлеи и кнопки.
class ProductCardMedia extends StatelessWidget {
  /// Создаёт медиа-блок карточки.
  const ProductCardMedia({
    required this.product,
    required this.pageController,
    required this.active,
    required this.videoFocus,
    required this.videoKey,
    required this.inCartQty,
    required this.canAddMore,
    required this.onPageChanged,
    required this.onAddToCart,
    super.key,
  });

  /// Товар.
  final Product product;

  /// Контроллер страниц галереи.
  final PageController pageController;

  /// Активно ли видео в фокусном ряду.
  final bool active;

  /// Контроллер фокуса видео.
  final VideoFocusController? videoFocus;

  /// Ключ видео в пуле.
  final GlobalKey videoKey;

  /// Количество товара в корзине.
  final int inCartQty;

  /// Можно ли добавить ещё одну единицу.
  final bool canAddMore;

  /// Смена слайда галереи.
  final ValueChanged<int> onPageChanged;

  /// Добавить товар в корзину.
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    final product = this.product;
    final images = product.allImages;
    final slideCount = (product.hasVideo ? 1 : 0) + images.length;
    final totalSlides = slideCount > 0 ? slideCount : 1;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AspectRatio(
            aspectRatio: 1000 / 1350,
            child: PageView.builder(
              controller: pageController,
              onPageChanged: onPageChanged,
              itemCount: totalSlides,
              itemBuilder: (context, index) {
                if (product.hasVideo && index == 0) {
                  return ProductCardVideoSlide(
                    product: product,
                    active: active,
                    videoFocus: videoFocus,
                    videoKey: videoKey,
                  );
                }
                final imageIndex = product.hasVideo ? index - 1 : index;
                final url = imageIndex < images.length
                    ? images[imageIndex]
                    : product.imageUrl;

                // Если main_image — берём готовый card-размер
                // из API (main_image_card). Иначе — обычный URL.
                final isMain = imageIndex == 0 || url == product.mainImage;
                final cdnUrl = isMain && product.mainImageCard != null
                    ? product.imageUrlCard
                    : CdnService.imageUrl(url);
                final fallbackUrl = CdnService.imageUrlFallback(url);

                return AppCachedImage(
                  imageUrl: cdnUrl,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.high,
                  fadeInDuration: Duration.zero,
                  placeholder: (_, _) => const SkeletonBox(
                    height: double.infinity,
                    borderRadius: 0,
                  ),
                  errorWidget: (_, _, error) {
                    return AppCachedImage(
                      imageUrl: fallbackUrl,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                      fadeInDuration: Duration.zero,
                      placeholder: (_, _) => const SkeletonBox(
                        height: double.infinity,
                        borderRadius: 0,
                      ),
                      errorWidget: (_, _, fallbackError) {
                        return const SkeletonBox(
                          height: double.infinity,
                          borderRadius: 0,
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ),

        // ⭐ ОВЕРЛЕЙ ОЦЕНКИ
        Positioned.fill(
          child: Consumer2<AuthProvider, RateableProvider>(
            builder: (context, auth, rateable, _) {
              if (!auth.isLoggedIn) return const SizedBox.shrink();
              if (!rateable.canRate(product.id)) {
                return const SizedBox.shrink();
              }

              return ProductCardRateOverlay(
                product: product,
                onRate: () async {
                  final item = {
                    'id': product.id,
                    'name': product.name,
                    'brand': product.brand,
                    'main_image': product.mainImage,
                    'order_date': '',
                    'price': product.price,
                  };
                  final result = await RateProductSheet.show(context, item, () {
                    rateable.markRated(product.id);
                  });
                  if (result ?? false) {
                    rateable.markRated(product.id);
                  }
                },
                onDismiss: () {
                  rateable.markRated(product.id);
                },
              );
            },
          ),
        ),

        // Шильдик акции
        if (product.badge != null)
          Positioned(
            bottom: 0,
            left: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: hexToColor(
                  product.badge?.color,
                  fallback: context.colors.brand,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomRight: Radius.circular(8),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (product.badge!.icon.isNotEmpty) ...[
                    Builder(
                      builder: (context) {
                        final iconSize = product.badge!.badgeType == 'sale'
                            ? 14.0
                            : 12.0;
                        return SvgPicture.string(
                          product.badge!.icon,
                          width: iconSize,
                          height: iconSize,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    product.badge!.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Сердечко избранного
        Positioned(
          top: 0,
          right: 0,
          child: Consumer2<AuthProvider, WishlistProvider>(
            builder: (context, auth, wishlist, _) {
              final inWishlist = wishlist.isInWishlist(product.id);
              return GestureDetector(
                key: ValueKey('pc_wishlist_${product.id}'),
                onTap: () {
                  if (!auth.isLoggedIn) {
                    MainShell.push<void>(context, const LoginScreen());
                    return;
                  }
                  HapticService.selection();
                  wishlist.toggle(product.id);
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  child: CustomPaint(
                    size: const Size(24, 22),
                    painter: inWishlist
                        ? ProductCardHeartFilledPainter(
                            color: context.colors.brand,
                          )
                        : ProductCardHeartOutlinePainter(
                            color: context.colors.textPrimary,
                          ),
                  ),
                ),
              );
            },
          ),
        ),

        // Корзина — с расширенной зоной нажатия
        Positioned(
          right: 0,
          bottom: -22,
          child: AbsorbPointer(
            absorbing: !canAddMore,
            child: GestureDetector(
              key: ValueKey('pc_cart_${product.id}'),
              onTap: onAddToCart,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 72,
                height: 72,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: canAddMore
                        ? (inCartQty > 0
                              ? context.colors.brand.withValues(alpha: 0.15)
                              : context.colors.brand)
                        : context.colors.textDisabled,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: canAddMore && inCartQty == 0
                        ? [
                            BoxShadow(
                              color: context.colors.brand.withValues(
                                alpha: 0.3,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: CustomPaint(
                      size: const Size(22, 22),
                      painter: ProductCardCartIconPainter(
                        color: canAddMore
                            ? (inCartQty > 0
                                  ? context.colors.brand
                                  : Colors.white)
                            : context.colors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
