// lib/screens/product/product_detail_screen.dart
import 'dart:async';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/catalog/catalog_screen.dart';
import 'package:beauty_rosha/screens/checkout/checkout_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_also_controller.dart';
import 'package:beauty_rosha/screens/product/product_detail_anchor.dart';
import 'package:beauty_rosha/services/analytics_service.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/services/product_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/product/product_about_panel.dart';
import 'package:beauty_rosha/widgets/product/product_bottom_bar.dart';
import 'package:beauty_rosha/widgets/product/product_detail_body.dart';
import 'package:beauty_rosha/widgets/product/product_purchased_banner.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

/// Детальная страница товара.
class ProductDetailScreen extends StatefulWidget {
  /// Создаёт [ProductDetailScreen].
  const ProductDetailScreen({required this.slug, super.key});

  /// URL-slug товара.
  final String slug;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  ProductDetail? _product;
  bool _loading = true;
  String? _error;
  final ScrollController _scrollController = ScrollController();
  String _currentSlug = '';

  // Позиция скролла для каждого slug (сохраняется при уходе)
  final Map<String, double> _savedOffsets = {};

  // 🔥 Оригинальный товар и его crossSells — галерея НЕ меняется при навигации
  // Якорь кросс-селлов (фиксация по группе; обновляется при смене).
  final _anchor = ProductDetailAnchor();
  double _headerOpacity = 0;
  bool _showAlsoTab = true;
  bool _disposed = false;

  double _bottomBarOpacity = 1;
  double _bannerOpacity = 1;
  final GlobalKey _tabsHeaderKey = GlobalKey();
  double _tabsHeaderY = double.infinity;

  final _also = ProductAlsoController();

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreen('product_${widget.slug}');
    _currentSlug = widget.slug;
    _also.addListener(_onAlsoChanged);
    _loadProduct();
    _scrollController.addListener(_onScroll);
    _updateStatusBar();
  }

  @override
  void dispose() {
    _disposed = true;
    _also
      ..removeListener(_onAlsoChanged)
      ..dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _safeSetState(VoidCallback fn) {
    if (!_disposed && mounted) setState(fn);
  }

  void _onAlsoChanged() {
    _safeSetState(() {});
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final offset = _scrollController.offset;
    final maxExtent = _scrollController.position.maxScrollExtent;

    final headerOpacity = (offset / 150).clamp(0.0, 1.0);
    if (headerOpacity != _headerOpacity) {
      _safeSetState(() => _headerOpacity = headerOpacity);
      _updateStatusBar();
    }

    if (_tabsHeaderY == double.infinity &&
        _tabsHeaderKey.currentContext != null) {
      final renderObject = _tabsHeaderKey.currentContext!.findRenderObject();
      if (renderObject is RenderBox) {
        try {
          var parent = renderObject.parent;
          RenderObject? viewport;
          while (parent != null) {
            if (parent.runtimeType.toString() == 'RenderViewport' ||
                parent.runtimeType.toString() == 'RenderViewportBase') {
              viewport = parent;
              break;
            }
            parent = parent.parent;
          }
          if (viewport != null) {
            final position = renderObject.localToGlobal(
              Offset.zero,
              ancestor: viewport,
            );
            _tabsHeaderY = position.dy;
          }
        } on Exception catch (_) {
          // Не удалось вычислить позицию — пропускаем.
        }
      }
    }

    if (_tabsHeaderY != double.infinity && _tabsHeaderY > 0) {
      final viewportHeight = _scrollController.position.viewportDimension;

      final startHide = _tabsHeaderY - viewportHeight * 0.3;
      final endHide = _tabsHeaderY;
      final progress = ((offset - startHide) / (endHide - startHide)).clamp(
        0.0,
        1.0,
      );
      final barOpacity = (1.0 - progress).clamp(0.0, 1.0);

      if ((barOpacity - _bottomBarOpacity).abs() > 0.01) {
        _safeSetState(() {
          _bottomBarOpacity = barOpacity;
          _bannerOpacity = barOpacity;
        });
      }
    }

    if (_showAlsoTab &&
        offset >= maxExtent - 500 &&
        !_also.loading &&
        _also.hasMore) {
      _loadAlsoProducts();
    }
  }

  void _updateStatusBar() {
    final isTransparent = _headerOpacity < 0.5;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isTransparent
            ? Brightness.dark
            : Brightness.light,
        statusBarBrightness: isTransparent ? Brightness.light : Brightness.dark,
      ),
    );
  }

  Future<void> _loadProduct() async {
    if (_currentSlug.isEmpty) return;
    _safeSetState(() {
      _loading = _product == null;
      _error = null;
    });

    final city = context.read<CityProvider>().city;
    ApiService.invalidateCache(prefix: '/api/products/detail');
    final product = await ProductService.getDetail(_currentSlug, city);

    if (_disposed || !mounted) return;

    _safeSetState(() {
      _product = product;
      _loading = false;
      // Якорь кросс-селлов: фиксируем при первой загрузке / переходе
      //    на товар вне текущей фиксации (смена группы) — новая фиксация.
      if (product != null) {
        _anchor.update(product, _currentSlug);
      }
    });

    // §2.13 (P1-9): cross_sells пуст → единая точка anchor.
    if (product != null &&
        product.crossSells.isEmpty &&
        !_anchor.hasCrossSells) {
      final anchor = _anchor.anchorProduct;
      if (anchor != null) {
        final items = await ProductService.getCrossSellsAnchor(
          anchor.id,
          product.id,
        );
        if (!_disposed && mounted && items.isNotEmpty) {
          _safeSetState(() => _anchor.crossSells = items);
        }
      }
    }
    if (!mounted) return;

    if (product != null) {
      if (product.allImages.isNotEmpty) {
        unawaited(SmartImageLoader().load(product.imageUrlDetail, priority: 0));

        Future<void>.delayed(const Duration(milliseconds: 500), () {
          if (_disposed || !mounted) return;
          for (final image in product.allImages.skip(1).take(3)) {
            SmartImageLoader().load(CdnService.imageUrl(image), priority: 80);
          }
        });
      }

      unawaited(
        AnalyticsService.logProductView(
          product.id,
          product.name,
          product.price,
        ),
      );
      unawaited(ProductService.trackView(product.id));
      if (product.crossSells.isNotEmpty) {
        unawaited(
          context.read<WishlistProvider>().checkBatch(
            product.crossSells.map((cs) => cs.id).toList(),
          ),
        );
      }
      if (product.upsells.isNotEmpty) {
        unawaited(
          context.read<WishlistProvider>().checkBatch(
            product.upsells.map((u) => u.id).toList(),
          ),
        );
      }
    }
  }

  void _navigateToProduct(String slug) {
    if (_currentSlug == slug) return;

    // Сохраняем offset текущего товара
    double currentOffset = 0;
    if (_scrollController.hasClients) {
      currentOffset = _scrollController.offset;
      _savedOffsets[_currentSlug] = currentOffset;
    }

    // Мгновенная замена товара (без анимации затухания)
    _currentSlug = slug;
    _also.reset();
    _safeSetState(() {
      _showAlsoTab = true;
    });
    _updateStatusBar();

    _loadProduct().then((_) {
      if (_disposed || !mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          final maxExtent = _scrollController.position.maxScrollExtent;
          final target = _savedOffsets[_currentSlug] ?? currentOffset;
          _scrollController.jumpTo(target.clamp(0.0, maxExtent));
        }
      });
    });
  }

  /// «Назад» — закрыть карточку и вернуться туда, откуда пришли
  /// (каталог / поиск / главная / избранное), а не на предыдущий товар.
  /// Переключение объёма и кроссов происходит ВНУТРИ карточки (без push),
  /// поэтому история товаров больше не нужна для «Назад».
  void _onBackPressed() {
    Navigator.pop(context);
  }

  void _showAboutPanel() {
    if (_product == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => ProductAboutPanel(product: _product!),
    );
  }

  void _navigateToBrand(String brand) {
    MainShell.push<void>(context, CatalogScreen(initialBrand: brand));
  }

  void _loadAlsoProducts() {
    final product = _product;
    if (product == null) return;
    unawaited(_also.load(product, wishlist: context.read<WishlistProvider>()));
  }

  Future<void> _buyNow() async {
    if (_product == null) return;

    if (!context.read<AuthProvider>().isLoggedIn) {
      unawaited(MainShell.push<void>(context, const LoginScreen()));
      return;
    }

    final cart = context.read<CartProvider>();
    final productId = _product!.id;

    cart.addItemFull(_product!.toCartItem(), 1);

    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    await cart.syncFromServer();

    cart
      ..toggleAll(selectAll: false)
      ..toggleItem(productId);

    if (!mounted) return;
    // Черновик создаёт CheckoutScreen (ensureDraft) — единая точка initiate.
    unawaited(
      MainShell.push<void>(context, CheckoutScreen(productIds: [productId])),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final bottomBarBottom = bottomPadding > 0 ? bottomPadding : 20.0;
    final bannerBottom = bottomBarBottom + 80;

    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final isTransparent = _headerOpacity < 0.5;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        // До скролла (прозрачный хедер): иконки по теме (белые/чёрные).
        // При скролле (красный хедер): всегда белые иконки
        statusBarIconBrightness: isTransparent
            ? (isDarkTheme ? Brightness.light : Brightness.dark)
            : Brightness.light,
        statusBarBrightness: isTransparent
            ? (isDarkTheme ? Brightness.dark : Brightness.light)
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: Stack(
          children: [
            ProductDetailBody(
              loading: _loading,
              error: _error,
              product: _product,
              scrollController: _scrollController,
              headerOpacity: _headerOpacity,
              showAlsoTab: _showAlsoTab,
              tabsHeaderKey: _tabsHeaderKey,
              alsoProducts: _also.products,
              alsoLoading: _also.loading,
              crossSells: _anchor.displayCrossSells,
              currentSlug: _currentSlug,
              onRetry: _loadProduct,
              onLoadAlso: _loadAlsoProducts,
              onTabChanged: (v) => _safeSetState(() => _showAlsoTab = v),
              onProductTap: _navigateToProduct,
              onAboutTap: _showAboutPanel,
              onBrandTap: _navigateToBrand,
              onBack: _onBackPressed,
              onToggleWishlist: _onToggleWishlist,
              onShare: _onShare,
            ),
            if (_product != null && !keyboardOpen) ...[
              Positioned(
                bottom: bannerBottom,
                left: 16,
                right: 16,
                child: IgnorePointer(
                  ignoring: _bannerOpacity < 0.05,
                  child: AnimatedOpacity(
                    opacity: _bannerOpacity,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    child: ProductPurchasedBanner(
                      productId: _product!.id,
                      purchased: _product!.purchased,
                      alreadyRated: _product!.alreadyRated,
                      item: {
                        'id': _product!.id,
                        'name': _product!.name,
                        'brand': _product!.brand,
                        'main_image':
                            _product!.mainImageCard ?? _product!.mainImage,
                        'order_date':
                            _product!.purchaseItem?['order_date'] ?? '',
                      },
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: bottomBarBottom,
                left: 16,
                right: 16,
                child: IgnorePointer(
                  ignoring: _bottomBarOpacity < 0.05,
                  child: AnimatedOpacity(
                    opacity: _bottomBarOpacity,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    child: ProductBottomBar(
                      product: _product!,
                      onBuyNow: _buyNow,
                    ),
                  ),
                ),
              ),
            ],
            Positioned(
              bottom: bottomPadding + 20,
              right: 40,
              child: AnimatedOpacity(
                opacity: _bottomBarOpacity < 0.05 ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                child: IgnorePointer(
                  ignoring: _bottomBarOpacity >= 0.05,
                  child: ScrollToTopButton(scrollController: _scrollController),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onToggleWishlist() {
    if (_product == null) return;
    HapticService.medium();
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      MainShell.push<void>(context, const LoginScreen());
      return;
    }
    context.read<WishlistProvider>().toggle(_product!.id);
  }

  void _onShare() {
    if (_product == null) return;
    final url = '${ApiConfig.baseUrl}/product/${_product!.slug}';
    final text = '${_product!.name}\n$url';
    final box = context.findRenderObject() as RenderBox?;
    SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: _product!.name,
        sharePositionOrigin: box != null
            ? box.localToGlobal(Offset.zero) & box.size
            : null,
      ),
    );
  }
}
