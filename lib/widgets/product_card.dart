// lib/widgets/product_card.dart
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/core/video_focus_controller.dart';
import 'package:beauty_rosha/core/video_focus_scope.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/widgets/product/product_original_icon.dart';
import 'package:beauty_rosha/widgets/product_card_media.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:visibility_detector/visibility_detector.dart';

// Транзитивный экспорт для 25 файлов (импорт ради скеллетонов).
export 'product_card_video_slide.dart' show kCardVideoAlignment, kCardVideoFit;
export 'skeletons/skeleton_box.dart';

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
                ProductCardMedia(
                  product: product,
                  pageController: _pageController,
                  active: active,
                  videoFocus: _videoFocus,
                  videoKey: _videoKey,
                  inCartQty: inCartQty,
                  canAddMore: canAddMore,
                  onPageChanged: (index) => setState(
                    () => _currentImage =
                        index % (displayDots > 0 ? displayDots : 1),
                  ),
                  onAddToCart: _addToCart,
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
                                    if (product.isOriginal)
                                      const WidgetSpan(
                                        alignment: PlaceholderAlignment.middle,
                                        child: Padding(
                                          padding: EdgeInsets.only(right: 2),
                                          child: ProductOriginalIcon(),
                                        ),
                                      ),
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
}
