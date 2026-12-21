// lib/widgets/product_card.dart
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/color_utils.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/core/video_focus_controller.dart';
import 'package:beauty_rosha/core/video_focus_scope.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/rateable_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
// Единый источник скеллетонов (SkeletonBox/ProductCardSkeleton/BannerSkeleton/QuickActionsSkeleton)
import 'package:beauty_rosha/widgets/common/skeleton_box.dart';
import 'package:beauty_rosha/widgets/rate_product_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

// Транзитивный экспорт для 25 файлов (импорт ради скеллетонов).
export 'common/skeleton_box.dart';

/// SSOT: fit видео в карточке (как web: object-fit cover, top center).
const BoxFit kCardVideoFit = BoxFit.cover;

/// SSOT: выравнивание видео в карточке (как web: object-position center top).
const Alignment kCardVideoAlignment = Alignment.topCenter;

/// Карточка товара (каталог, поиск, рекомендации).
class ProductCard extends StatefulWidget {
  /// Создаёт карточку.
  const ProductCard({
    required this.product,
    super.key,
    this.searchQuery,
    this.searchPosition,
  });

  /// Товар.
  final Product product;

  /// Поисковый запрос (подсветка).
  final String? searchQuery;

  /// Позиция в выдаче.
  final int? searchPosition;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  int _currentImage = 0;
  late final PageController _pageController;

  bool _imagesPrecached = false;
  final GlobalKey _videoKey = GlobalKey();
  VideoFocusController? _videoFocus;
  bool _registered = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _videoFocus = VideoFocusScope.maybeOf(context);
    if (!_registered && _videoFocus != null) {
      _videoFocus!.register(_videoKey, hasVideo: widget.product.hasVideo);
      _registered = true;
    }
    if (!_imagesPrecached) {
      _imagesPrecached = true;
      _precacheImages();
    }
  }

  void _precacheImages() {
    for (final image in widget.product.allImages) {
      final url = CdnService.imageUrl(image);
      _precacheWithRetry(url, 3);
    }
  }

  Future<void> _precacheWithRetry(String url, int attempts) async {
    try {
      await precacheImage(AppCachedImageProvider(url), context);
    } on Exception catch (_) {
      if (attempts > 1) {
        Future<void>.delayed(
          const Duration(seconds: 1),
          () => _precacheWithRetry(url, attempts - 1),
        );
      }
    }
  }

  void _onVisibilityChanged(bool visible) {
    // no-op: фокус — VideoFocusController (SSOT), не VisibilityDetector.
  }

  @override
  void dispose() {
    _videoFocus?.unregister(_videoKey);
    _videoFocus?.pool.release(_videoKey);
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _logSearchClick() async {
    final query = widget.searchQuery;
    final position = widget.searchPosition;
    if (query == null || query.isEmpty || position == null) return;

    try {
      await ApiService.post(
        '/api/search/log-click',
        {'query': query, 'product_id': widget.product.id, 'position': position},
        retry: false,
        timeout: const Duration(seconds: 3),
      );
    } on Exception catch (_) {
      // Не ломаем UX, если логирование упало
    }
  }

  void _addToCart() {
    final product = widget.product;
    if (!product.inStock) return;

    final cart = context.read<CartProvider>();
    final currentQty = cart.getQuantity(product.id);
    if (currentQty >= product.stock) return;

    cart.addItemFull({
      'product_id': product.id,
      'quantity': 1,
      'name': product.name,
      'slug': product.slug,
      'price': product.price,
      'sale_price': product.salePrice,
      'card_price': product.cardPrice,
      'main_image': product.mainImage ?? '',
      'stock': product.stock,
      'brand': product.brand ?? '',
      'category_id': null,
      'unavailable': false,
    }, 1);
  }

  String _pluralReviews(int count) {
    final mod10 = count % 10;
    final mod100 = count % 100;
    if (mod10 == 1 && mod100 != 11) return 'оценка';
    if ([2, 3, 4].contains(mod10) && ![12, 13, 14].contains(mod100)) {
      return 'оценки';
    }
    return 'оценок';
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final images = product.allImages;
    final maxDots = (product.hasVideo ? 1 : 0) + images.length;
    final displayDots = maxDots > 5 ? 5 : maxDots;
    final cart = context.watch<CartProvider>();
    final inCartQty = cart.getQuantity(product.id);
    final canAddMore = product.inStock && inCartQty < product.stock;

    final videoFocus = VideoFocusScope.maybeOf(context);
    final active = videoFocus?.activeKey == _videoKey;
    final preload = videoFocus?.preloadKey == _videoKey;
    final url = widget.product.videoUrlForPlayback;

    if (videoFocus != null && url != null) {
      if (active) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          await videoFocus.pool.acquire(_videoKey, url);
          if (!mounted) return;
          await videoFocus.pool.play(_videoKey);
          if (mounted) setState(() {});
        });
      } else if (preload) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          await videoFocus.pool.acquire(_videoKey, url, preload: true);
          if (mounted) setState(() {});
        });
      } else if (videoFocus.pool.contains(_videoKey)) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          await videoFocus.pool.pause(_videoKey);
        });
      }
    }

    return VisibilityDetector(
      key: ValueKey('product_${product.id}'),
      onVisibilityChanged: (info) {
        _onVisibilityChanged(info.visibleFraction > 0.1);
      },
      child: GestureDetector(
        key: _videoKey,
        onTap: () {
          _logSearchClick();
          MainShell.push<void>(
            context,
            ProductDetailScreen(slug: product.slug),
          );
        },
        child: ClipRect(
          child: ColoredBox(
            color: context.colors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: AspectRatio(
                        aspectRatio: 1000 / 1350,
                        child: PageView.builder(
                          controller: _pageController,
                          onPageChanged: (index) => setState(
                            () => _currentImage =
                                index % (displayDots > 0 ? displayDots : 1),
                          ),
                          itemCount: _getTotalSlides(),
                          itemBuilder: (context, index) {
                            if (product.hasVideo && index == 0) {
                              return _buildVideoSlide(active);
                            }
                            final imageIndex = product.hasVideo
                                ? index - 1
                                : index;
                            final url = imageIndex < images.length
                                ? images[imageIndex]
                                : product.imageUrl;

                            // Если main_image — берём готовый card-размер
                            // из API (main_image_card). Иначе — обычный URL.
                            final isMain =
                                imageIndex == 0 || url == product.mainImage;
                            final cdnUrl =
                                isMain && product.mainImageCard != null
                                ? product.imageUrlCard
                                : CdnService.imageUrl(url);
                            final fallbackUrl = CdnService.imageUrlFallback(
                              url,
                            );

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

                          return _RateOverlay(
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
                              final result = await RateProductSheet.show(
                                context,
                                item,
                                () {
                                  rateable.markRated(product.id);
                                },
                              );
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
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
                                    final iconSize =
                                        product.badge!.badgeType == 'sale'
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
                                MainShell.push<void>(
                                  context,
                                  const LoginScreen(),
                                );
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
                                    ? _HeartFilledPainter(
                                        color: context.colors.brand,
                                      )
                                    : _HeartOutlinePainter(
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
                          onTap: _addToCart,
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
                                          ? context.colors.brand.withValues(
                                              alpha: 0.15,
                                            )
                                          : context.colors.brand)
                                    : context.colors.textDisabled,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: canAddMore && inCartQty == 0
                                    ? [
                                        BoxShadow(
                                          color: context.colors.brand
                                              .withValues(alpha: 0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: CustomPaint(
                                  size: const Size(22, 22),
                                  painter: _CartIconPainter(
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
                ),

                // Точки пагинации
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: SizedBox(
                    height: 5,
                    child: displayDots > 1
                        ? Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(displayDots, (index) {
                                final isActive = _currentImage == index;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: isActive ? 16 : 5,
                                  height: 5,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? context.colors.brand
                                        : context.colors.border,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                );
                              }),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),

                // 🔥 Цена и название — устойчивая вёрстка
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 2, 8, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Цена — фиксированной высоты
                        SizedBox(
                          height: 24,
                          child: Builder(
                            builder: (context) {
                              final display = product.priceDisplay;
                              if (display == null) {
                                return const SizedBox.shrink();
                              }

                              if (display.isSale) {
                                return Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    context.formatPrice(
                                      display.primaryPrice,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: context.colors.error,
                                      prefix: '% ',
                                      maxLines: 1,
                                    ),
                                    if (display.secondaryPrice != null) ...[
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: context.formatPrice(
                                          display.secondaryPrice!,
                                          fontSize: 13,
                                          color: context.colors.textMuted,
                                          decoration:
                                              TextDecoration.lineThrough,
                                          maxLines: 1,
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              }

                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  if (display.showCardIcon) ...[
                                    Transform.translate(
                                      offset: const Offset(0, 2),
                                      child: Icon(
                                        Icons.credit_card_rounded,
                                        size: 22,
                                        color: context.colors.brand,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  context.formatPrice(
                                    display.primaryPrice,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.brand,
                                    maxLines: 1,
                                  ),
                                  if (display.secondaryPrice != null) ...[
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: context.formatPrice(
                                        display.secondaryPrice!,
                                        fontSize: 13,
                                        color: context.colors.textMuted,
                                        decoration:
                                            display.strikethroughSecondary
                                            ? TextDecoration.lineThrough
                                            : null,
                                        maxLines: 1,
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Название — одна строка
                        Text.rich(
                          TextSpan(
                            children:
                                product.brand != null &&
                                    product.brand!.isNotEmpty
                                ? [
                                    TextSpan(
                                      text: '${product.brand} ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                    const TextSpan(
                                      text: '/ ',
                                      style: TextStyle(fontSize: 13),
                                    ),
                                    TextSpan(
                                      text: product.name,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: context.colors.textMuted,
                                      ),
                                    ),
                                  ]
                                : [
                                    TextSpan(
                                      text: product.name,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: context.colors.textMuted,
                                      ),
                                    ),
                                  ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        // Рейтинг — одна строка
                        if (product.reviewCount > 0) ...[
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.star,
                                size: 14,
                                color: context.colors.warning,
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  '${product.averageRating.toStringAsFixed(1)}'
                                  ' • ${product.reviewCount} '
                                  '${_pluralReviews(product.reviewCount)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: context.colors.textMuted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int _getTotalSlides() {
    final images = widget.product.allImages;
    final count = (widget.product.hasVideo ? 1 : 0) + images.length;
    return count > 0 ? count : 1;
  }

  Widget _buildVideoSlide(bool active) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.product.allImages.isNotEmpty)
          AppCachedImage(
            imageUrl: widget.product.imageUrlCard,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
            fadeInDuration: Duration.zero,
            placeholder: (_, _) =>
                const SkeletonBox(height: double.infinity, borderRadius: 0),
            errorWidget: (_, _, _) => AppCachedImage(
              imageUrl: widget.product.imageUrl,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
              fadeInDuration: Duration.zero,
              errorWidget: (_, _, _) =>
                  const SkeletonBox(height: double.infinity, borderRadius: 0),
            ),
          )
        else
          Container(color: context.colors.surfaceAlt),

        if (active &&
            _videoFocus != null &&
            _videoFocus!.pool.isInitialized(_videoKey) &&
            _videoFocus!.pool.controller(_videoKey) != null)
          AnimatedOpacity(
            opacity: 1,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child: ClipRect(
              child: FittedBox(
                fit: kCardVideoFit,
                alignment: kCardVideoAlignment,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: _videoFocus!.pool
                      .controller(_videoKey)!
                      .value
                      .size
                      .width,
                  height: _videoFocus!.pool
                      .controller(_videoKey)!
                      .value
                      .size
                      .height,
                  child: VideoPlayer(_videoFocus!.pool.controller(_videoKey)!),
                ),
              ),
            ),
          ),

        Positioned(
          top: 6,
          left: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'Видео',
              style: TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ========== ОВЕРЛЕЙ ДЛЯ ОЦЕНКИ ==========

class _RateOverlay extends StatefulWidget {
  const _RateOverlay({
    required this.product,
    required this.onRate,
    required this.onDismiss,
  });
  final Product product;
  final VoidCallback onRate;
  final VoidCallback onDismiss;

  @override
  State<_RateOverlay> createState() => _RateOverlayState();
}

class _RateOverlayState extends State<_RateOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnim;
  late Animation<double> _opacityAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnim = Tween<double>(begin: 1, end: 1.08).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _opacityAnim = Tween<double>(begin: 0.6, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return GestureDetector(
          onTap: widget.onRate,
          behavior: HitTestBehavior.opaque,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Opacity(
                    opacity: _opacityAnim.value.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: _scaleAnim.value,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.star_rounded,
                                size: 28,
                                color: context.colors.border,
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.star_rounded,
                                size: 28,
                                color: context.colors.border,
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.star_rounded,
                                size: 28,
                                color: context.colors.border,
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.star_rounded,
                                size: 28,
                                color: context.colors.border,
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.star_rounded,
                                size: 28,
                                color: context.colors.border,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.95),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              'Оценить товар',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: context.colors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: GestureDetector(
                    onTap: widget.onDismiss,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ========== ИКОНКИ ==========

class _CartIconPainter extends CustomPainter {
  _CartIconPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final scale = size.width / 24;
    canvas.scale(scale);

    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    canvas.drawCircle(const Offset(8, 20.5), 2, paint);
    canvas.drawCircle(const Offset(19, 20.5), 2, paint);

    final path = Path()
      ..moveTo(2, 2)
      ..lineTo(5, 2)
      ..lineTo(7.5, 14.5)
      ..cubicTo(7.7, 15.3, 8.5, 16, 9.5, 16)
      ..lineTo(19, 16)
      ..cubicTo(20, 16, 20.8, 15.3, 21, 14.5)
      ..lineTo(22.5, 6.5)
      ..lineTo(6.5, 6.5);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeartOutlinePainter extends CustomPainter {
  _HeartOutlinePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final scaleX = size.width / 23;
    final scaleY = size.height / 21;
    canvas.drawPath(
      Path()
        ..moveTo(11.5 * scaleX, 19.5 * scaleY)
        ..cubicTo(
          5.5 * scaleX,
          15 * scaleY,
          1 * scaleX,
          10.8 * scaleY,
          1 * scaleX,
          7 * scaleY,
        )
        ..cubicTo(
          1 * scaleX,
          4.2 * scaleY,
          3.1 * scaleX,
          1.5 * scaleY,
          6.5 * scaleX,
          1.5 * scaleY,
        )
        ..cubicTo(
          8 * scaleX,
          1.5 * scaleY,
          9.5 * scaleX,
          2 * scaleY,
          10.7 * scaleX,
          3 * scaleY,
        )
        ..lineTo(11.5 * scaleX, 3 * scaleY)
        ..lineTo(12.3 * scaleX, 2.2 * scaleY)
        ..cubicTo(
          13.5 * scaleX,
          1.3 * scaleY,
          15 * scaleX,
          1.5 * scaleY,
          16.5 * scaleX,
          1.5 * scaleY,
        )
        ..cubicTo(
          19.9 * scaleX,
          1.5 * scaleY,
          22 * scaleX,
          4.2 * scaleY,
          22 * scaleX,
          7 * scaleY,
        )
        ..cubicTo(
          22 * scaleX,
          10.8 * scaleY,
          17.5 * scaleX,
          15 * scaleY,
          11.5 * scaleX,
          19.5 * scaleY,
        )
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeartFilledPainter extends CustomPainter {
  _HeartFilledPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final scaleX = size.width / 23;
    final scaleY = size.height / 21;
    canvas.drawPath(
      Path()
        ..moveTo(11.5 * scaleX, 19.5 * scaleY)
        ..cubicTo(
          5.5 * scaleX,
          15 * scaleY,
          1 * scaleX,
          10.8 * scaleY,
          1 * scaleX,
          7 * scaleY,
        )
        ..cubicTo(
          1 * scaleX,
          4.2 * scaleY,
          3.1 * scaleX,
          1.5 * scaleY,
          6.5 * scaleX,
          1.5 * scaleY,
        )
        ..cubicTo(
          8 * scaleX,
          1.5 * scaleY,
          9.5 * scaleX,
          2 * scaleY,
          10.7 * scaleX,
          3 * scaleY,
        )
        ..lineTo(11.5 * scaleX, 3 * scaleY)
        ..lineTo(12.3 * scaleX, 2.2 * scaleY)
        ..cubicTo(
          13.5 * scaleX,
          1.3 * scaleY,
          15 * scaleX,
          1.5 * scaleY,
          16.5 * scaleX,
          1.5 * scaleY,
        )
        ..cubicTo(
          19.9 * scaleX,
          1.5 * scaleY,
          22 * scaleX,
          4.2 * scaleY,
          22 * scaleX,
          7 * scaleY,
        )
        ..cubicTo(
          22 * scaleX,
          10.8 * scaleY,
          17.5 * scaleX,
          15 * scaleY,
          11.5 * scaleX,
          19.5 * scaleY,
        )
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
