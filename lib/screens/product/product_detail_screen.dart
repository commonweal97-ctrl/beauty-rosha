// lib/screens/product/product_detail_screen.dart
import 'dart:async';
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/catalog/catalog_screen.dart';
import 'package:beauty_rosha/screens/checkout/checkout_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_questions_screen.dart';
import 'package:beauty_rosha/screens/product/product_reviews_screen.dart';
import 'package:beauty_rosha/services/analytics_service.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/services/product_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/product/podeli_banner.dart';
import 'package:beauty_rosha/widgets/product/product_about_panel.dart';
import 'package:beauty_rosha/widgets/product/product_bottom_bar.dart';
import 'package:beauty_rosha/widgets/product/product_cross_sells.dart';
import 'package:beauty_rosha/widgets/product/product_delivery_estimate.dart';
import 'package:beauty_rosha/widgets/product/product_gallery.dart';
import 'package:beauty_rosha/widgets/product/product_price_block.dart';
import 'package:beauty_rosha/widgets/product/product_purchased_banner.dart';
import 'package:beauty_rosha/widgets/product/product_rating_section.dart';
import 'package:beauty_rosha/widgets/product/product_variant_buttons.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
  static const _logTag = 'ProductDetailScreen';

  ProductDetail? _product;
  bool _loading = true;
  String? _error;
  final ScrollController _scrollController = ScrollController();
  String _currentSlug = '';

  // Позиция скролла для каждого slug (сохраняется при уходе)
  final Map<String, double> _savedOffsets = {};

  // 🔥 Оригинальный товар и его crossSells — галерея НЕ меняется при навигации
  // Якорь кросс-селлов (фиксация по группе; обновляется при смене).
  ProductDetail? _anchorProduct;
  List<ProductCrossSell> _anchorCrossSells = const [];
  double _headerOpacity = 0;
  bool _showAlsoTab = true;
  bool _disposed = false;

  double _bottomBarOpacity = 1;
  double _bannerOpacity = 1;
  final GlobalKey _tabsHeaderKey = GlobalKey();
  double _tabsHeaderY = double.infinity;

  List<Product> _alsoProducts = [];
  bool _alsoLoading = false;
  bool _alsoHasMore = true;
  int _alsoPage = 1;

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreen('product_${widget.slug}');
    _currentSlug = widget.slug;
    _loadProduct();
    _scrollController.addListener(_onScroll);
    _updateStatusBar();
  }

  @override
  void dispose() {
    _disposed = true;
    _scrollController.dispose();
    super.dispose();
  }

  void _safeSetState(VoidCallback fn) {
    if (!_disposed && mounted) setState(fn);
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
        !_alsoLoading &&
        _alsoHasMore) {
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
        if (_anchorProduct == null) {
          _anchorProduct = product;
          _anchorCrossSells = product.crossSells;
        } else {
          final inAnchor =
              _anchorCrossSells.any((cs) => cs.slug == _currentSlug) ||
              _anchorProduct!.slug == _currentSlug;
          if (!inAnchor) {
            _anchorProduct = product;
            _anchorCrossSells = product.crossSells;
          }
        }
      }
    });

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
    _safeSetState(() {
      _alsoProducts = [];
      _alsoPage = 1;
      _alsoHasMore = true;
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

  Future<void> _loadAlsoProducts() async {
    if (_alsoLoading || !_alsoHasMore || _product == null) return;

    _safeSetState(() => _alsoLoading = true);

    final existingIds = <int>{}
      ..add(_product!.id)
      ..addAll(_alsoProducts.map((p) => p.id));

    var newProducts = <Product>[];
    var hasMoreFromApi = true;

    if (_alsoPage == 1) {
      final result = await ApiService.get(
        '/api/recommendations/product',
        queryParams: {'product_id': _product!.id.toString(), 'limit': '24'},
      );

      if (_disposed || !mounted) return;

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'loadAlsoProducts(product) failed: '
          '${result.errorOrNull?.message}',
        );
        hasMoreFromApi = false;
      } else {
        final data = result.valueOrNull?['data'];
        final productsJson = _extractProductList(data);
        final allProducts = productsJson
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList();
        newProducts = allProducts
            .where((p) => !existingIds.contains(p.id))
            .toList();
        _alsoPage = 2;
      }
    } else {
      final apiPage = _alsoPage - 1;

      final result = await ApiService.get(
        '/api/recommendations/user',
        queryParams: {'page': apiPage.toString(), 'limit': '24'},
      );

      if (_disposed || !mounted) return;

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'loadAlsoProducts(user, page=$apiPage) failed: '
          '${result.errorOrNull?.message}',
        );
        hasMoreFromApi = false;
      } else {
        final data = result.valueOrNull?['data'];
        final productsJson = _extractProductList(data);
        hasMoreFromApi = data is Map && data['has_more'] == true;

        final allProducts = productsJson
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList();
        newProducts = allProducts
            .where((p) => !existingIds.contains(p.id))
            .toList();
      }
    }

    if (!mounted) return;

    _safeSetState(() {
      _alsoProducts.addAll(newProducts);
      _alsoLoading = false;

      if (newProducts.isNotEmpty) {
        _alsoPage++;
      } else if (_alsoPage == 2) {
        _alsoPage++;
      }

      _alsoHasMore = hasMoreFromApi;
    });

    if (newProducts.isNotEmpty) {
      unawaited(
        context.read<WishlistProvider>().checkBatch(
          newProducts.map((p) => p.id).toList(),
        ),
      );
    }
  }

  List<dynamic> _extractProductList(dynamic data) {
    if (data is Map) {
      final raw = data['products'];
      if (raw is List) return raw;
      return const [];
    }
    if (data is List) return data;
    return const [];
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

  String? _shortDescription(String? html) {
    if (html == null) return null;
    final text = html.replaceAll(RegExp('<[^>]+>'), '');
    final cut = text.length > 120 ? text.substring(0, 120) : text;
    return '$cut...';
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
            _buildBody(),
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

  /// 🔥 Блок кросс-селлов внизу: фиксирован по группе (anchor), рамка едет.
  /// Внутри группы — стабилен. При смене — новая фиксация (в _loadProduct).
  List<ProductCrossSell> get _displayCrossSells {
    final anchor = _anchorProduct;
    if (anchor == null) return _anchorCrossSells;

    final items = <ProductCrossSell>[];
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    items.add(
      ProductCrossSell(
        id: anchor.id,
        name: anchor.name,
        slug: anchor.slug,
        price: anchor.price,
        salePrice: anchor.salePrice,
        cardPrice: anchor.cardPrice,
        mainImage: anchor.mainImage,
        gallery: anchor.gallery,
        stock: anchor.stock,
      ),
    );
    for (final cs in _anchorCrossSells) {
      if (cs.id != anchor.id) items.add(cs);
    }
    return items;
  }

  Widget _buildBody() {
    if (_loading) {
      return Center(
        child: CircularProgressIndicator(color: context.colors.brand),
      );
    }
    if (_error != null || _product == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 64, color: context.colors.border),
            const SizedBox(height: 16),
            Text(
              _error ?? 'Товар не найден',
              style: TextStyle(fontSize: 16, color: context.colors.textMuted),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadProduct,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.brand,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Повторить'),
            ),
          ],
        ),
      );
    }

    final product = _product!;

    return Stack(
      children: [
        AnimatedOpacity(
          opacity: 1,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    SizedBox(
                      height: (MediaQuery.of(context).padding.top - 8).clamp(
                        0.0,
                        double.infinity,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(20),
                        ),
                      ),
                      child: Stack(
                        children: [
                          Column(
                            children: [
                              ProductGallery(
                                images: product.allImagesDetail,
                                heroTag: 'product_${product.id}',
                                videoUrl: product.videoUrl,
                                salePercent: product.hasSale
                                    ? product.salePercent
                                    : null,
                              ),
                              ProductPriceBlock(product: product),
                            ],
                          ),
                          if (product.badge != null &&
                              product.badge!.isNotEmpty)
                            Positioned(
                              top: 0,
                              left: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: product.badgeColor != null
                                      ? _parseColor(
                                          product.badgeColor!,
                                          context,
                                        )
                                      : context.colors.brand,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(20),
                                    bottomRight: Radius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  product.badge!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
              if (product.variants.length >= 2)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.only(top: 4, bottom: 4),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ProductVariantButtons(
                      variants: product.variants,
                      currentId: product.id,
                      onSelect: (v) => _navigateToProduct(v.slug),
                    ),
                  ),
                ),
              if (_displayCrossSells.isNotEmpty)
                SliverToBoxAdapter(
                  child: ProductCrossSells(
                    crossSells: _displayCrossSells,
                    currentSlug: _currentSlug,
                    onTap: _navigateToProduct,
                  ),
                ),
              if (product.effectivePrice <= 30000)
                SliverToBoxAdapter(
                  child: PodeliBanner(
                    price: product.effectivePrice,
                    productImage: product.imageUrlCard,
                  ),
                ),

              /// 🔥 Тап по карточке рейтинга → экран отзывов.
              /// 🔥 Тап по карточке вопросов → экран вопросов.
              SliverToBoxAdapter(
                child: ProductRatingSection(
                  product: product,
                  reviewPhotos: product.reviewPhotos,
                  onReviewsTap: () => MainShell.push<void>(
                    context,
                    ProductReviewsScreen(
                      productId: product.id,
                      productName: product.name,
                      initialReviewCount: product.reviewCount,
                      averageRating: product.averageRating,
                    ),
                  ),
                  onQuestionsTap: () => MainShell.push<void>(
                    context,
                    ProductQuestionsScreen(
                      productId: product.id,
                      productName: product.name,
                      initialQuestionCount: product.questionCount,
                    ),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ProductDeliveryEstimate(delivery: product.delivery),
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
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
                          onTap: () => _navigateToBrand(product.brand!),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.surfaceAlt,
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
                          product.description!
                                      .replaceAll(RegExp('<[^>]+>'), '')
                                      .length >
                                  120
                              ? (_shortDescription(product.description) ?? '')
                              : product.description!.replaceAll(
                                  RegExp('<[^>]+>'),
                                  '',
                                ),
                          style: TextStyle(
                            fontSize: 14,
                            color: context.colors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: _showAboutPanel,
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
                ),
              ),
              _buildTabsHeader(),
              if (_showAlsoTab)
                _buildAlsoGrid()
              else
                _buildUpsellsGrid(product),
              const SliverToBoxAdapter(child: SizedBox(height: 180)),
            ],
          ),
        ),
        Positioned(top: 0, left: 0, right: 0, child: _buildAppBar()),
      ],
    );
  }

  Color _parseColor(String hex, BuildContext context) {
    try {
      var colorStr = hex.replaceFirst('#', '');
      if (colorStr.length == 6) colorStr = 'FF$colorStr';
      return Color(int.parse(colorStr, radix: 16));
    } on Exception catch (_) {
      return context.colors.brand;
    }
  }

  Widget _buildTabsHeader() {
    return SliverToBoxAdapter(
      child: Container(
        key: _tabsHeaderKey,
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _buildTab('Смотрите также', _showAlsoTab, () {
                _safeSetState(() => _showAlsoTab = true);
              }),
              const SizedBox(width: 8),
              _buildTab('Покупают вместе', !_showAlsoTab, () {
                _safeSetState(() => _showAlsoTab = false);
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String text, bool isActive, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? context.colors.surfaceAlt : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive
                    ? context.colors.textPrimary
                    : context.colors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAlsoGrid() {
    if (_alsoProducts.isEmpty && !_alsoLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadAlsoProducts();
      });
    }

    if (_alsoLoading && _alsoProducts.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(color: context.colors.brand),
        ),
      );
    }

    if (_alsoProducts.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Text(
              'Нет товаров',
              style: TextStyle(color: context.colors.textMuted),
            ),
          ),
        ),
      );
    }

    return SliverGrid(
      gridDelegate: const AdaptiveProductGridDelegate(),
      delegate: SliverChildBuilderDelegate((context, index) {
        if (index >= _alsoProducts.length) {
          return const ProductCardSkeleton();
        }
        return ProductCard(product: _alsoProducts[index]);
      }, childCount: _alsoProducts.length + (_alsoLoading ? 4 : 0)),
    );
  }

  Widget _buildUpsellsGrid(ProductDetail product) {
    final upsells = product.upsells;

    if (upsells.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Text(
              'Нет товаров',
              style: TextStyle(color: context.colors.textMuted),
            ),
          ),
        ),
      );
    }

    return SliverGrid(
      gridDelegate: const AdaptiveProductGridDelegate(),
      delegate: SliverChildBuilderDelegate((context, index) {
        final u = upsells[index];
        return ProductCard(
          product: Product(
            id: u.id,
            name: u.name,
            slug: u.slug,
            price: u.price,
            salePrice: u.salePrice,
            cardPrice: u.cardPrice,
            stock: u.stock,
            mainImage: u.mainImage,
            gallery: u.gallery,
          ),
        );
      }, childCount: upsells.length),
    );
  }

  Widget _buildAppBar() {
    final isTransparent = _headerOpacity < 0.5;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      decoration: BoxDecoration(
        color: context.colors.brand.withValues(alpha: _headerOpacity),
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
                  onPressed: _onBackPressed,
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
            if (_product != null)
              Positioned(
                left: 48,
                right: 96,
                top: 0,
                bottom: 0,
                child: Opacity(
                  opacity: _headerOpacity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _product!.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      if (_product!.hasSale)
                        context.formatPrice(
                          _product!.salePrice!,
                          fontSize: 12,
                          color: Colors.white70,
                        )
                      else
                        context.formatPrice(
                          _product!.cardPrice ?? _product!.price,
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
                  Consumer<WishlistProvider>(
                    builder: (context, wishlist, _) {
                      final inWishlist =
                          _product != null &&
                          wishlist.isInWishlist(_product!.id);
                      return Container(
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
                          onPressed: () {
                            if (_product != null) {
                              HapticService.medium();
                              final auth = context.read<AuthProvider>();
                              if (!auth.isLoggedIn) {
                                MainShell.push<void>(
                                  context,
                                  const LoginScreen(),
                                );
                                return;
                              }
                              wishlist.toggle(_product!.id);
                            }
                          },
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shape: const CircleBorder(),
                            minimumSize: const Size(36, 36),
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      );
                    },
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
                      onPressed: () {
                        if (_product == null) return;
                        final url =
                            '${ApiConfig.baseUrl}/product/${_product!.slug}';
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
                      },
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
