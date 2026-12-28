// lib/screens/catalog/catalog_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/scroll_utils.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/screens/catalog/also_products_pager.dart';
import 'package:beauty_rosha/screens/catalog/catalog_sheets.dart';
import 'package:beauty_rosha/screens/catalog/widgets/catalog_content.dart';
import 'package:beauty_rosha/screens/catalog/widgets/catalog_search_view.dart';
import 'package:beauty_rosha/services/analytics_service.dart';
import 'package:beauty_rosha/services/catalog_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Каталог (категории/бренд/поиск).
class CatalogScreen extends StatefulWidget {
  /// Создаёт экран.
  const CatalogScreen({
    super.key,
    this.initialCategoryId,
    this.initialBrand,
    this.initialBrandId,
    this.initialSearch = false,
    this.initialSort,
    this.searchQuery,
    this.fromMenu = false,
  });

  /// Начальная категория.
  final int? initialCategoryId;

  /// Начальный бренд.
  final String? initialBrand;

  /// ID бренда (если известен — без async-поиска по /api/brands).
  final int? initialBrandId;

  /// Ozon-fix: открыть сразу в режиме поиска (фокус на SearchBar).
  final bool initialSearch;

  /// Начальная сортировка.
  final String? initialSort;

  /// Поисковый запрос.
  final String? searchQuery;

  /// Открыт из меню.
  final bool fromMenu;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  bool _isSearchActive = false;
  bool _hadResultsBeforeFocus = false; // Ozon-fix: были ли результаты до фокуса

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _priceFromController = TextEditingController();
  final TextEditingController _priceToController = TextEditingController();
  late final AlsoProductsPager _alsoPager;
  int? _brandId;
  String? _brandLogo;

  Future<void> _loadBrandId(String brandName) async {
    // SSOT: CatalogService.getBrandsList (Brand.id / Brand.name)
    final brands = await CatalogService.getBrandsList();

    if (!mounted) return;

    for (final b in brands) {
      if (b.name.toLowerCase() == brandName.toLowerCase()) {
        final brandId = b.id;
        if (!mounted) return;
        setState(() => _brandId = brandId);
        if (brandId != null) {
          unawaited(
            context.read<FavoriteBrandsProvider>().checkBatch([brandId]),
          );
        }
        return;
      }
    }
  }

  Future<void> _loadBrandLogo(String brandName) async {
    // SSOT: CatalogService.getBrandsList (Brand.logoUrl / Brand.name)
    final brands = await CatalogService.getBrandsList();

    if (!mounted) return;

    for (final b in brands) {
      if (b.name.toLowerCase() == brandName.toLowerCase()) {
        final logo = b.logoUrl ?? '';
        final brandId = b.id;
        if (!mounted || logo.isEmpty) return;
        setState(() {
          _brandLogo = logo;
          if (brandId != null) _brandId = brandId;
        });
        return;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _alsoPager = AlsoProductsPager()..addListener(_onAlsoChanged);
    AnalyticsService.logScreen('catalog');
    // Ozon-fix: белые системные иконки (батарея, Wi-Fi) на красном фоне.
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light, // Android
        statusBarBrightness: Brightness.dark, // iOS
      ),
    );
    if (widget.initialSearch) {
      _isSearchActive = true;
    }
    final catalog = context.read<CatalogProvider>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.searchQuery != null && widget.searchQuery!.isNotEmpty) {
        // Deep link /search?q=... — открываем с поиском
        catalog.loadWithParams(
          context,
          q: widget.searchQuery,
          brand: widget.initialBrand,
        );
      } else if (widget.initialCategoryId != null) {
        catalog.loadWithParams(context, categoryId: widget.initialCategoryId);
      } else if (widget.initialBrand != null) {
        catalog.loadWithParams(context, brand: widget.initialBrand);
        final id = widget.initialBrandId;
        if (id != null) {
          setState(() => _brandId = id);
        } else {
          _loadBrandId(widget.initialBrand!);
        }
        _loadBrandLogo(widget.initialBrand!);
      } else {
        catalog
          ..loadProducts(context)
          ..loadCategories()
          ..loadBrands();
      }

      if (widget.initialSort != null) {
        catalog
          ..setSort(widget.initialSort!)
          ..refreshProducts();
      }

      if (catalog.stock == 'all') {
        catalog.setStock('in_stock');
      }
    });
    _scrollController.addListener(_onScroll);
  }

  void _onAlsoChanged() {
    if (mounted) setState(() {});
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    if (currentScroll >= maxScroll - 1000) {
      final search = context.read<SearchProvider>();
      // поиск листает SearchResults сам (SearchProvider.loadMore)
      if (search.isSearching) return;
      final catalog = context.read<CatalogProvider>();

      if (catalog.isLoading || _alsoPager.loading) return;

      if (catalog.hasMore) {
        catalog.loadProducts(context);
      } else if (catalog.products.isNotEmpty && _alsoPager.hasMore) {
        _loadAlsoProducts();
      }
    }
  }

  Future<void> _loadAlsoProducts() async {
    final catalog = context.read<CatalogProvider>();
    final rec = context.read<HomeRecommendationProvider>();
    await _alsoPager.loadNext(
      catalogProducts: catalog.products,
      loadSimilar: rec.loadSimilarProducts,
    );
  }

  void _resetAlsoProducts() => _alsoPager.reset();

  @override
  void dispose() {
    _scrollController.dispose();
    _priceFromController.dispose();
    _priceToController.dispose();
    _alsoPager.removeListener(_onAlsoChanged);
    _alsoPager.dispose();
    super.dispose();
  }

  void _scrollToTop() => scrollToTop(_scrollController);

  void _resetSearch() {
    context.read<SearchProvider>().clearSearch();
    setState(() {});
  }

  void _showSortSheet() => showCatalogSortSheet(
    context,
    onResetAlso: _resetAlsoProducts,
    onScrollToTop: _scrollToTop,
  );

  void _showPriceSheet() =>
      showCatalogPriceSheet(context, onApplyFilter: _applyFilter);

  void _showColorSheet() =>
      showCatalogColorSheet(context, onApplyFilter: _applyFilter);

  Future<void> _showBrandSheet() => showCatalogBrandSheet(
    context,
    onResetAlso: _resetAlsoProducts,
    onScrollToTop: _scrollToTop,
  );

  void _applyFilter({
    String? color,
    String? stock,
    String? brand,
    String? priceFrom,
    String? priceTo,
  }) => applyCatalogFilter(
    context,
    color: color,
    stock: stock,
    brand: brand,
    priceFrom: priceFrom,
    priceTo: priceTo,
    onResetAlso: _resetAlsoProducts,
    onScrollToTop: _scrollToTop,
  );

  void _showStockSheet() =>
      showCatalogStockSheet(context, onApplyFilter: _applyFilter);

  Future<void> _showCategorySheet() => showCatalogCategorySheet(
    context,
    onResetAlso: _resetAlsoProducts,
    onScrollToTop: _scrollToTop,
  );

  Future<void> _showFiltersSheet() => showCatalogFiltersSheet(
    context,
    onResetAlso: _resetAlsoProducts,
    onScrollToTop: _scrollToTop,
  );

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    // Ozon-fix: если есть categoryId (Гель) — заголовок = категория, НЕ бренд.
    // SearchBar/скрытый заголовок — только для «чистого» бренда (без категории).
    final hasCategory = catalog.categoryId != null;
    final hasBrand =
        !hasCategory && catalog.brand != null && catalog.brand!.isNotEmpty;

    String? brandLogo;
    int? brandId;
    if (hasBrand) {
      brandId = _brandId;
      brandLogo = _brandLogo;

      if (brandLogo == null || brandLogo.isEmpty) {
        for (final b in catalog.brandsList) {
          if (b.name == catalog.brand) {
            brandLogo = b.logoUrl;
            brandId ??= b.id;
            break;
          }
        }
      }
    }

    return Scaffold(
      backgroundColor: context.colors.surface,
      // WB-style: розовая шапка (стрелка, название, сортировка, фильтры).
      // В поиске — свой header (без дубля).
      appBar: _isSearchActive
          ? null
          : AppBar(
              backgroundColor: context.colors.brand,
              elevation: 0,
              centerTitle: true,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    setState(() => _isSearchActive = true);
                  }
                },
              ),
              title: Consumer<CatalogProvider>(
                builder: (context, catalog, _) => Text(
                  catalog.categoryName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.swap_vert, color: Colors.white),
                  onPressed: _showSortSheet,
                ),
                IconButton(
                  icon: const Icon(Icons.tune, color: Colors.white),
                  onPressed: _showFiltersSheet,
                ),
              ],
              systemOverlayStyle: const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                statusBarBrightness: Brightness.dark,
              ),
            ),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: _isSearchActive
            ? CatalogSearchView(
                scrollController: _scrollController,
                alsoPager: _alsoPager,
                onLoadAlso: _loadAlsoProducts,
                onPriceTap: _showPriceSheet,
                onBrandTap: _showBrandSheet,
                onStockTap: _showStockSheet,
                onColorTap: _showColorSheet,
                onResetTap: _resetSearch,
                hasPrice:
                    _priceFromController.text.isNotEmpty ||
                    _priceToController.text.isNotEmpty,
                hadResultsBeforeFocus: _hadResultsBeforeFocus,
                onHadResultsBeforeFocusChanged: (value) =>
                    _hadResultsBeforeFocus = value,
                onSort: _showSortSheet,
                onFilters: _showFiltersSheet,
                onDeactivate: () => setState(() => _isSearchActive = false),
              )
            : CatalogContent(
                catalog: catalog,
                alsoPager: _alsoPager,
                scrollController: _scrollController,
                hasBrand: hasBrand,
                brandId: brandId,
                brandLogo: brandLogo,
                bottomPadding: bottomPadding,
                onRefresh: () async {
                  final catalog = context.read<CatalogProvider>();
                  await catalog.loadProducts(context, refresh: true);
                },
                onShowPriceSheet: _showPriceSheet,
                onShowBrandSheet: _showBrandSheet,
                onShowColorSheet: _showColorSheet,
                onShowCategorySheet: _showCategorySheet,
                onShowStockSheet: _showStockSheet,
              ),
      ),
    );
  }
}
