// lib/screens/catalog/catalog_screen.dart
import 'dart:async';
import 'dart:math';

import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/brand.dart';
import 'package:beauty_rosha/models/category.dart';
import 'package:beauty_rosha/models/filter_result.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/screens/catalog/filter_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/services/analytics_service.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/filters_service.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:beauty_rosha/widgets/search_bar.dart';
import 'package:beauty_rosha/widgets/search_results.dart';
import 'package:beauty_rosha/widgets/search_suggestions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Каталог (категории/бренд/поиск).
class CatalogScreen extends StatefulWidget {
  /// Создаёт экран.
  const CatalogScreen({
    super.key,
    this.initialCategoryId,
    this.initialBrand,
    this.initialSearch = false,
    this.initialSort,
    this.searchQuery,
    this.fromMenu = false,
  });

  /// Начальная категория.
  final int? initialCategoryId;

  /// Начальный бренд.
  final String? initialBrand;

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
  static const _logTag = 'CatalogScreen';

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _priceFromController = TextEditingController();
  final TextEditingController _priceToController = TextEditingController();
  List<Product> _alsoProducts = [];
  bool _alsoLoading = false;
  bool _alsoHasMore = true;
  int _alsoPage = 1;
  int? _brandId;
  String? _brandLogo;

  Future<void> _loadBrandId(String brandName) async {
    final result = await ApiService.get('/api/brands');

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadBrandId failed: ${result.errorOrNull?.message}',
      );
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! List) return;

    for (final b in data.whereType<Map<String, dynamic>>()) {
      if (b['name'].toString().toLowerCase() == brandName.toLowerCase()) {
        final id = b['id'];
        final brandId = id is int ? id : int.tryParse(id?.toString() ?? '');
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
    final result = await ApiService.get('/api/brands');

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadBrandLogo failed: ${result.errorOrNull?.message}',
      );
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! List) return;

    for (final b in data.whereType<Map<String, dynamic>>()) {
      if (b['name'].toString().toLowerCase() == brandName.toLowerCase()) {
        final logo = (b['logo_url'] ?? b['image_url'] ?? '').toString();
        final id = b['id'];
        final brandId = id is int ? id : int.tryParse(id?.toString() ?? '');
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
        _loadBrandId(widget.initialBrand!);
        _loadBrandLogo(widget.initialBrand!);
      } else {
        catalog.loadProducts(context);
        catalog.loadCategories();
        catalog.loadBrands();
      }

      if (widget.initialSort != null) {
        catalog.setSort(widget.initialSort!);
        catalog.refreshProducts();
      }

      if (catalog.stock == 'all') {
        catalog.setStock('in_stock');
      }
    });
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    if (currentScroll >= maxScroll - 1000) {
      final catalog = context.read<CatalogProvider>();

      if (catalog.isLoading || _alsoLoading) return;

      if (catalog.hasMore) {
        catalog.loadProducts(context);
      } else if (catalog.products.isNotEmpty && _alsoHasMore) {
        _loadAlsoProducts();
      }
    }
  }

  Future<void> _loadAlsoProducts() async {
    if (_alsoLoading || !_alsoHasMore) return;

    _alsoLoading = true;
    if (mounted) setState(() {});

    try {
      final catalog = context.read<CatalogProvider>();

      final existingIds = <int>{};
      existingIds.addAll(catalog.products.map((p) => p.id));
      existingIds.addAll(_alsoProducts.map((p) => p.id));

      var newProducts = <Product>[];
      var hasMoreFromApi = true;

      if (_alsoPage == 1) {
        final firstProductId = catalog.products.isNotEmpty
            ? catalog.products.first.id
            : null;

        if (firstProductId != null) {
          final rec = context.read<HomeRecommendationProvider>();
          final similarProducts = await rec.loadSimilarProducts(firstProductId);

          newProducts = similarProducts
              .where((p) => !existingIds.contains(p.id))
              .toList();
        }

        _alsoPage = 2;
        hasMoreFromApi = true;
      } else {
        final apiPage = _alsoPage - 1;

        final result = await ApiService.get(
          '/api/recommendations/user',
          queryParams: {'page': apiPage.toString(), 'limit': '24'},
        );

        if (!mounted) return;

        if (result.isFailure) {
          AppLogger.warning(
            _logTag,
            'loadAlsoProducts(page=$apiPage) failed: '
            '${result.errorOrNull?.message}',
          );
          hasMoreFromApi = false;
        } else {
          final data = result.valueOrNull?['data'];
          final productsJson = _extractProductList(data);
          hasMoreFromApi = asBool(asMap(data)?['has_more']) ?? false;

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

      setState(() {
        _alsoProducts.addAll(newProducts);
        _alsoLoading = false;

        if (newProducts.isNotEmpty) {
          _alsoPage++;
        } else if (_alsoPage == 2) {
          _alsoPage++;
          _alsoHasMore = true;
        } else {
          _alsoHasMore = hasMoreFromApi;
        }
      });
    } catch (e, st) {
      AppLogger.error(_logTag, 'loadAlsoProducts failed', e, st);
      if (!mounted) return;
      setState(() {
        _alsoLoading = false;
        _alsoHasMore = false;
      });
    }
  }

  List<dynamic> _extractProductList(dynamic data) {
    if (data is Map) {
      final raw = asMap(data)?['products'];
      if (raw is List) return raw;
      return const [];
    }
    if (data is List) return data;
    return const [];
  }

  void _resetAlsoProducts() {
    setState(() {
      _alsoProducts = [];
      _alsoPage = 1;
      _alsoHasMore = true;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _priceFromController.dispose();
    _priceToController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showSortSheet() {
    final catalog = context.read<CatalogProvider>();
    final sorts = [
      {'key': 'popular', 'label': 'Популярные'},
      {'key': 'price_asc', 'label': 'Дешевле'},
      {'key': 'price_desc', 'label': 'Дороже'},
      {'key': 'newest', 'label': 'Новинки'},
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Какие товары показывать сначала',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            ...sorts.map(
              (s) =>
                  _buildSortOption(s['label']!, catalog.sort == s['key'], () {
                    Navigator.pop(ctx);
                    final search = context.read<SearchProvider>();
                    if (search.isSearching) {
                      search.setSort(s['key']!);
                    } else {
                      catalog.setSort(s['key']!);
                      _resetAlsoProducts();
                      _scrollToTop();
                      catalog.loadProducts(context, refresh: true);
                    }
                  }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? context.colors.brandLight : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected
                      ? context.colors.brand
                      : context.colors.textPrimary,
                ),
              ),
            ),
            if (isSelected)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: context.colors.brand,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 14),
              ),
          ],
        ),
      ),
    );
  }

  void _showPriceSheet() {
    final catalog = context.read<CatalogProvider>();
    // Ozon-fix: цены в БД/каталоге — RUB. Пользователь видит BYN (RUB / rate).
    final currency = context.read<CurrencyProvider>();
    _priceFromController.text = catalog.priceFrom != null
        ? currency.convert(catalog.priceFrom!).toStringAsFixed(0)
        : '';
    _priceToController.text = catalog.priceTo != null
        ? currency.convert(catalog.priceTo!).toStringAsFixed(0)
        : '';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Цена, ${currency.symbol}',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
                fontFamily: currency.fontFamily,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _buildPriceInput('От', _priceFromController)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '—',
                    style: TextStyle(
                      color: context.colors.textMuted,
                      fontSize: 18,
                    ),
                  ),
                ),
                Expanded(child: _buildPriceInput('До', _priceToController)),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (catalog.priceFrom != null || catalog.priceTo != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _applyFilter();
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide(color: context.colors.border),
                      ),
                      child: Text(
                        'Сбросить',
                        style: TextStyle(
                          color: context.colors.textSecondary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                if (catalog.priceFrom != null || catalog.priceTo != null)
                  const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final from = double.tryParse(_priceFromController.text);
                      final to = double.tryParse(_priceToController.text);
                      Navigator.pop(ctx);
                      _applyFilter(
                        priceFrom: from?.toString(),
                        priceTo: to?.toString(),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.colors.brand,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Применить',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showColorSheet() {
    final catalog = context.read<CatalogProvider>();
    final searchController = TextEditingController();

    // Ozon-fix: future/query/allColors — ВНЕ StatefulBuilder,
    // иначе setSheetState пересоздаёт builder и сбрасывает query.
    final future = _loadColorsForSheet(catalog);
    var allColors = <Map<String, dynamic>>[];
    var query = '';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          // Ozon-fix: цвета — с сервера (FiltersService.colors).

          return FutureBuilder<List<Map<String, dynamic>>>(
            future: future,
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return _buildColorSheetLoading(ctx);
              }
              allColors = snap.data ?? [];
              final filtered = query.isEmpty
                  ? allColors
                  : allColors
                        .where(
                          (c) => (c['name'] ?? '')
                              .toString()
                              .toLowerCase()
                              .contains(query.toLowerCase()),
                        )
                        .toList();

              return GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: ColoredBox(
                  color: Colors.transparent,
                  child: GestureDetector(
                    onTap: () {},
                    child: DraggableScrollableSheet(
                      initialChildSize: 0.7,
                      minChildSize: 0.4,
                      maxChildSize: 0.95,
                      builder: (ctx, scrollController) => Container(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(ctx).viewInsets.bottom,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                              child: Column(
                                children: [
                                  Center(
                                    child: Container(
                                      width: 40,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: context.colors.border,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Цвет',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: context.colors.surfaceAlt,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: TextField(
                                      controller: searchController,
                                      onChanged: (val) => setSheetState(() {
                                        query = val;
                                      }),
                                      decoration: InputDecoration(
                                        hintText: 'Поиск цвета...',
                                        hintStyle: TextStyle(
                                          color: context.colors.textDisabled,
                                          fontSize: 14,
                                        ),
                                        prefixIcon: Icon(
                                          Icons.search,
                                          color: context.colors.textDisabled,
                                          size: 20,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                              ),
                            ),
                            Expanded(
                              child: filtered.isEmpty
                                  ? Center(
                                      child: Text(
                                        'Цвета не найдены',
                                        style: TextStyle(
                                          color: context.colors.textMuted,
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      controller: scrollController,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      itemCount: filtered.length + 1,
                                      itemBuilder: (ctx, i) {
                                        if (i == 0) {
                                          // «Все цвета» (сброс)
                                          return _colorRow(
                                            ctx,
                                            null,
                                            'Все цвета',
                                            catalog.color == null,
                                            () {
                                              Navigator.pop(ctx);
                                              _applyFilter();
                                            },
                                          );
                                        }
                                        final c = filtered[i - 1];
                                        final name = (c['name'] ?? '')
                                            .toString();
                                        final hex = (c['hex'] ?? '#ccc')
                                            .toString();
                                        final isSelected =
                                            catalog.color == name;
                                        return _colorRow(
                                          ctx,
                                          hex,
                                          name,
                                          isSelected,
                                          () {
                                            Navigator.pop(ctx);
                                            _applyFilter(color: name);
                                          },
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _loadColorsForSheet(
    CatalogProvider catalog,
  ) async {
    final search = context.read<SearchProvider>();
    if (search.isSearching) {
      return FiltersService.colors(
        q: search.query,
        brand: search.brand,
        priceFrom: search.priceFrom != null && search.priceFrom!.isNotEmpty
            ? double.tryParse(search.priceFrom!)
            : null,
        priceTo: search.priceTo != null && search.priceTo!.isNotEmpty
            ? double.tryParse(search.priceTo!)
            : null,
        stock: search.stock,
      );
    }
    return FiltersService.colors(
      brand: catalog.brand,
      categoryId: catalog.categoryId,
      priceFrom: catalog.priceFrom,
      priceTo: catalog.priceTo,
      stock: catalog.stock,
    );
  }

  Widget _buildColorSheetLoading(BuildContext ctx) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _colorRow(
    BuildContext ctx,
    String? hex,
    String name,
    bool isSelected,
    VoidCallback onTap,
  ) {
    var color = Colors.transparent;
    if (hex != null) {
      try {
        var h = hex.replaceAll('#', '');
        if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
        color = Color(int.parse('FF$h', radix: 16));
      } catch (_) {}
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? context.colors.brandLight
              : context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? context.colors.brand : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            if (hex != null) ...[
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.colors.border),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? context.colors.brand
                      : context.colors.textSecondary,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check, size: 18, color: context.colors.brand),
          ],
        ),
      ),
    );
  }

  Future<void> _showBrandSheet() async {
    final catalog = context.read<CatalogProvider>();
    final search = context.read<SearchProvider>();
    final searchController = TextEditingController();

    // Ozon-fix: в режиме поиска — бренды из выборки (FiltersService.brands с q).
    List<Brand> brands;
    if (search.isSearching) {
      final list = await FiltersService.brands(
        q: search.query,
        brand: search.brand,
        priceFrom: search.priceFrom != null && search.priceFrom!.isNotEmpty
            ? double.tryParse(search.priceFrom!)
            : null,
        priceTo: search.priceTo != null && search.priceTo!.isNotEmpty
            ? double.tryParse(search.priceTo!)
            : null,
        stock: search.stock,
      );
      brands = list.map((m) {
        final name = (m['name'] ?? '').toString();
        return Brand(
          id: (m['id'] ?? 0) as int?,
          name: name,
          logoUrl: (m['logo_url'] ?? '').toString(),
          initials: (m['initials'] ?? '').toString().isNotEmpty
              ? (m['initials'] ?? '').toString()
              : (name.isNotEmpty
                    ? name
                          .substring(0, name.length < 2 ? name.length : 2)
                          .toUpperCase()
                    : '?'),
        );
      }).toList();
    } else {
      brands = catalog.brandsList;
    }
    if (!mounted) return;
    // Ozon-fix: query — ВНЕ StatefulBuilder, иначе setSheetState сбрасывает поиск.
    var query = '';

    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        useRootNavigator: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filteredBrands = query.isEmpty
                ? List<Brand>.from(brands)
                : brands
                      .where(
                        (b) =>
                            b.name.toLowerCase().contains(query.toLowerCase()),
                      )
                      .toList();
            return GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: ColoredBox(
                color: Colors.transparent,
                child: GestureDetector(
                  onTap: () {},
                  child: DraggableScrollableSheet(
                    initialChildSize: 0.7,
                    minChildSize: 0.4,
                    maxChildSize: 0.95,
                    builder: (ctx, scrollController) => Container(
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                            child: Column(
                              children: [
                                Center(
                                  child: Container(
                                    width: 40,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: context.colors.border,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Бренд',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: context.colors.surfaceAlt,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: TextField(
                                    controller: searchController,
                                    onChanged: (val) => setSheetState(() {
                                      query = val;
                                    }),
                                    decoration: InputDecoration(
                                      hintText: 'Поиск бренда...',
                                      hintStyle: TextStyle(
                                        color: context.colors.textDisabled,
                                        fontSize: 14,
                                      ),
                                      prefixIcon: Icon(
                                        Icons.search,
                                        color: context.colors.textDisabled,
                                        size: 20,
                                      ),
                                      border: InputBorder.none,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                          Expanded(
                            child: filteredBrands.isEmpty
                                ? Center(
                                    child: Text(
                                      'Бренды не найдены',
                                      style: TextStyle(
                                        color: context.colors.textMuted,
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    controller: scrollController,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    itemCount: filteredBrands.length + 1,
                                    itemBuilder: (_, i) {
                                      if (i == 0) {
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: Material(
                                            color: Colors.transparent,
                                            child: ListTile(
                                              leading: Container(
                                                width: 40,
                                                height: 40,
                                                decoration: BoxDecoration(
                                                  color: catalog.brand == null
                                                      ? context.colors.brand
                                                      : context
                                                            .colors
                                                            .surfaceAlt,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Icon(
                                                  Icons.grid_view,
                                                  size: 20,
                                                  color: catalog.brand == null
                                                      ? Colors.white
                                                      : context
                                                            .colors
                                                            .textMuted,
                                                ),
                                              ),
                                              title: Text(
                                                'Все бренды',
                                                style: TextStyle(
                                                  fontWeight:
                                                      catalog.brand == null
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              trailing: catalog.brand == null
                                                  ? Icon(
                                                      Icons.check,
                                                      color:
                                                          context.colors.brand,
                                                    )
                                                  : null,
                                              onTap: () {
                                                Navigator.pop(ctx);
                                                catalog.setBrand(null);
                                                _resetAlsoProducts();
                                                _scrollToTop();
                                                catalog.loadProducts(
                                                  context,
                                                  refresh: true,
                                                );
                                              },
                                            ),
                                          ),
                                        );
                                      }
                                      final brand = filteredBrands[i - 1];
                                      final isSelected =
                                          catalog.brand == brand.name;
                                      return Material(
                                        color: Colors.transparent,
                                        child: ListTile(
                                          leading: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: context.colors.surface,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Center(
                                              child:
                                                  brand.logoUrl != null &&
                                                      brand.logoUrl!.isNotEmpty
                                                  ? ImageLoader(
                                                      imageUrl: brand.logoUrl,
                                                      width: 32,
                                                      height: 32,
                                                      borderRadius: 8,
                                                      errorIcon: Icons.business,
                                                      errorIconSize: 12,
                                                    )
                                                  : Text(
                                                      brand.name.isNotEmpty
                                                          ? brand.name
                                                                .substring(
                                                                  0,
                                                                  min(
                                                                    2,
                                                                    brand
                                                                        .name
                                                                        .length,
                                                                  ),
                                                                )
                                                                .toUpperCase()
                                                          : '?',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: isSelected
                                                            ? context
                                                                  .colors
                                                                  .brand
                                                            : context
                                                                  .colors
                                                                  .textMuted,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                          title: Text(
                                            brand.name,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: isSelected
                                                  ? context.colors.brand
                                                  : context.colors.textPrimary,
                                            ),
                                          ),
                                          trailing: isSelected
                                              ? Icon(
                                                  Icons.check,
                                                  color: context.colors.brand,
                                                )
                                              : null,
                                          onTap: () {
                                            Navigator.pop(ctx);
                                            catalog.setBrand(brand.name);
                                            _resetAlsoProducts();
                                            _scrollToTop();
                                            catalog.loadProducts(
                                              context,
                                              refresh: true,
                                            );
                                          },
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _applyFilter({
    String? color,
    String? stock,
    String? brand,
    String? priceFrom,
    String? priceTo,
  }) {
    final search = context.read<SearchProvider>();
    if (search.isSearching) {
      search.applyFilters(
        color: color,
        stock: stock,
        brand: brand,
        priceFrom: priceFrom,
        priceTo: priceTo,
      );
    } else {
      final catalog = context.read<CatalogProvider>();
      if (color != null) catalog.setColor(color);
      if (stock != null) catalog.setStock(stock);
      if (brand != null) catalog.setBrand(brand);
      if (priceFrom != null || priceTo != null) {
        catalog.setPriceRange(
          priceFrom != null && priceFrom.isNotEmpty
              ? double.tryParse(priceFrom)
              : null,
          priceTo != null && priceTo.isNotEmpty
              ? double.tryParse(priceTo)
              : null,
        );
      }
      _resetAlsoProducts();
      _scrollToTop();
      catalog.loadProducts(context, refresh: true);
    }
  }

  void _showStockSheet() {
    final catalog = context.read<CatalogProvider>();
    final search = context.read<SearchProvider>();
    final currentStock = search.isSearching ? search.stock : catalog.stock;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Наличие',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            _buildStockOption('Все товары', 'all', currentStock, () {
              Navigator.pop(ctx);
              _applyFilter(stock: 'all');
            }),
            _buildStockOption('В наличии', 'in_stock', currentStock, () {
              Navigator.pop(ctx);
              _applyFilter(stock: 'in_stock');
            }),
            _buildStockOption(
              'Нет в наличии',
              'out_of_stock',
              currentStock,
              () {
                Navigator.pop(ctx);
                _applyFilter(stock: 'out_of_stock');
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildStockOption(
    String label,
    String value,
    String current,
    VoidCallback onTap,
  ) {
    final isSelected = current == value;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? context.colors.brandLight : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected
                      ? context.colors.brand
                      : context.colors.textPrimary,
                ),
              ),
            ),
            if (isSelected)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: context.colors.brand,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 14),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCategorySheet() async {
    final catalog = context.read<CatalogProvider>();
    if (catalog.categories.isEmpty) {
      await catalog.loadCategories();
    }
    if (!mounted) return;

    var filteredCategories = catalog.categories;
    if (catalog.brand != null && catalog.brand!.isNotEmpty) {
      final result = await ApiService.get(
        '/api/categories',
        queryParams: {'brand': catalog.brand},
      );

      if (!mounted) return;

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'loadCategories(brand) failed: ${result.errorOrNull?.message}',
        );
      } else {
        final data = result.valueOrNull?['data'];
        if (data is List) {
          filteredCategories = data
              .whereType<Map<String, dynamic>>()
              .map(Category.fromJson)
              .toList();
        }
      }
    }

    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        useRootNavigator: true,
        builder: (ctx) => _CategorySheetContent(
          currentCategoryId: catalog.categoryId,
          allCategories: filteredCategories,
          onSelect: (categoryId) {
            Navigator.pop(ctx);
            catalog.setCategory(categoryId);
            _resetAlsoProducts();
            _scrollToTop();
            catalog.loadProducts(context, refresh: true);
          },
        ),
      ),
    );
  }

  Future<void> _showFiltersSheet() async {
    final catalog = context.read<CatalogProvider>();
    // Ozon-fix: FilterScreen возвращает FilterResult (свой локальный state),
    // CatalogScreen применяет к СВОЕМУ (shell) catalog → loadProducts (API с фильтрами).
    final result = await MainShell.push<FilterResult?>(
      context,
      FilterScreen(
        categoryId: catalog.categoryId,
        brand: catalog.brand,
        priceFrom: catalog.priceFrom,
        priceTo: catalog.priceTo,
        stock: catalog.stock,
        minPrice: catalog.minPrice,
        maxPrice: catalog.maxPrice,
      ),
      fullscreen: true,
    );

    if (result == null) return; // закрыли без «Применить»
    if (!mounted) return; // async gap: виджет мог быть размонтирован

    // Применяем результат к shell catalog.
    // Ozon-fix: categoryId — контекст экрана, НЕ фильтр. Не трогаем.
    if (result.brand != catalog.brand) {
      catalog.setBrand(result.brand);
    }
    if (result.color != catalog.color) {
      catalog.setColor(result.color);
    }
    if (result.stock != null && result.stock != catalog.stock) {
      catalog.setStock(result.stock!);
    }
    // Ozon-fix: цена в фильтре — в валюте пользователя (BYN).
    // Бэкенд фильтрует в RUB → конвертируем BYN → RUB.
    final currency = context.read<CurrencyProvider>();
    var priceFromRub = result.priceFrom;
    var priceToRub = result.priceTo;
    if (currency.currency != 'RUB') {
      if (priceFromRub != null) priceFromRub = priceFromRub * currency.rate;
      if (priceToRub != null) priceToRub = priceToRub * currency.rate;
    }
    if (priceFromRub != catalog.priceFrom || priceToRub != catalog.priceTo) {
      catalog.setPriceRange(priceFromRub, priceToRub);
    }

    // Загружаем товары с новыми фильтрами (API /api/products?brand=...&category_id=...).
    unawaited(catalog.loadProducts(context, refresh: true));

    // UI: сброс «показать ещё» и скролл вверх.
    _resetAlsoProducts();
    _scrollToTop();
  }

  Widget _buildPriceInput(String label, TextEditingController controller) {
    final currency = context.watch<CurrencyProvider>();
    final rate = currency.rate > 0 ? currency.rate : 1.0;
    final minPrice = context.read<CatalogProvider>().minPrice;
    final maxPrice = context.read<CatalogProvider>().maxPrice;
    final hint = label == 'От'
        ? (minPrice > 0 ? (minPrice / rate).toStringAsFixed(0) : label)
        : (maxPrice > 0 ? (maxPrice / rate).toStringAsFixed(0) : label);
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: context.colors.textMuted),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 14, right: 6),
          child: Text(
            currency.symbol,
            style: TextStyle(
              fontSize: currency.fontFamily == 'NBRB' ? 22 : 16,
              fontFamily: currency.fontFamily,
              color: context.colors.textMuted,
            ),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(),
        filled: true,
        fillColor: context.colors.surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        isDense: true,
      ),
    );
  }

  String _pluralItems(int n) {
    final m10 = n % 10;
    final m100 = n % 100;
    if (m10 == 1 && m100 != 11) return 'товар';
    if ([2, 3, 4].contains(m10) && ![12, 13, 14].contains(m100)) {
      return 'товара';
    }
    return 'товаров';
  }

  Widget _buildSearchBody() {
    final search = context.watch<SearchProvider>();
    if (search.isSearching) {
      return SearchResults(
        scrollController: _scrollController,
        onPriceTap: _showPriceSheet,
        onBrandTap: _showBrandSheet,
        onStockTap: _showStockSheet,
        onColorTap: _showColorSheet,
        onResetTap: () {
          search.clearSearch();
          setState(() {});
        },
        hasPrice:
            _priceFromController.text.isNotEmpty ||
            _priceToController.text.isNotEmpty,
        hasBrand: search.query.isNotEmpty,
        hasStock: true,
        hasAnyFilter: search.query.isNotEmpty,
      );
    }
    return SearchSuggestions(
      onOpenPage: (url) {
        Navigator.pushNamed(context, url);
      },
      onApplySearch: () {},
    );
  }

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
            ? LayoutBuilder(
                builder: (context, constraints) {
                  final search = context.watch<SearchProvider>();
                  final isResults = search.isSearching;
                  // Ozon-fix: header высота 66 (фокус) ↔ 110 (результаты, со стрелкой/иконками).
                  final headerHeight = isResults
                      ? 120.0
                      : 66.0; // +10 (стрелка+иконки+SearchBar)
                  final topPadding = MediaQuery.of(context).padding.top;
                  return Stack(
                    children: [
                      // Контент — с отступом сверху (header + статус-бар).
                      Padding(
                        padding: EdgeInsets.only(
                          top: topPadding + headerHeight,
                        ),
                        child: _buildSearchBody(),
                      ),
                      // Кастомный header (красный, анимированный).
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        height: topPadding + headerHeight,
                        decoration: BoxDecoration(color: context.colors.brand),
                        child: SafeArea(
                          bottom: false,
                          child: Column(
                            children: [
                              // Верхняя панель (стрелка + иконки) — при результатах.
                              AnimatedSize(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                child: isResults
                                    ? Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(
                                              Icons.arrow_back,
                                              color: Colors.white,
                                            ),
                                            onPressed: () {
                                              // Ozon-fix: из результатов — вернуться к подсказкам.
                                              final search = context
                                                  .read<SearchProvider>();
                                              _hadResultsBeforeFocus = false;
                                              search.resetResults();
                                            },
                                          ),
                                          const Spacer(),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.swap_vert,
                                              color: Colors.white,
                                            ),
                                            onPressed: _showSortSheet,
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.tune,
                                              color: Colors.white,
                                            ),
                                            onPressed: _showFiltersSheet,
                                          ),
                                        ],
                                      )
                                    : const SizedBox.shrink(),
                              ),
                              // SearchBar (всегда).
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  12,
                                ),
                                child: AppSearchBar(
                                  showCancel: !isResults,
                                  onFocus: () {
                                    final search = context
                                        .read<SearchProvider>();
                                    if (search.isSearching) {
                                      _hadResultsBeforeFocus = true;
                                    }
                                  },
                                  onCancel: () {
                                    final search = context
                                        .read<SearchProvider>();
                                    if (_hadResultsBeforeFocus) {
                                      // Были результаты до фокуса — вернуться к результатам.
                                      _hadResultsBeforeFocus = false;
                                      search.performSearch(search.query);
                                    } else {
                                      // Фокус без результатов — назад.
                                      setState(() => _isSearchActive = false);
                                      search.clearSearch();
                                      if (Navigator.canPop(context)) {
                                        Navigator.pop(context);
                                      }
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              )
            : Stack(
                children: [
                  Column(
                    children: [
                      Expanded(
                        child: RefreshIndicator(
                          color: context.colors.brand,
                          onRefresh: () async {
                            final catalog = context.read<CatalogProvider>();
                            await catalog.loadProducts(context, refresh: true);
                          },
                          child: CustomScrollView(
                            controller: _scrollController,
                            slivers: [
                              if (catalog.products.isEmpty && catalog.isLoading)
                                SliverFillRemaining(
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: context.colors.brand,
                                    ),
                                  ),
                                )
                              else ...[
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: 12),
                                ),
                                if (hasBrand) ...[
                                  SliverToBoxAdapter(
                                    child: Consumer<FavoriteBrandsProvider>(
                                      builder: (context, favProvider, _) {
                                        final isFav =
                                            brandId != null &&
                                            favProvider.isFavorite(brandId);
                                        return Container(
                                          margin: const EdgeInsets.symmetric(),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: context.colors.surface,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: 0.04,
                                                ),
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
                                                  color:
                                                      context.colors.surfaceAlt,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child:
                                                    brandLogo != null &&
                                                        brandLogo.isNotEmpty
                                                    ? ImageLoader(
                                                        imageUrl: brandLogo,
                                                        width: 42,
                                                        height: 42,
                                                        borderRadius: 8,
                                                        errorIcon:
                                                            Icons.business,
                                                        errorIconSize: 16,
                                                      )
                                                    : Center(
                                                        child: Text(
                                                          catalog
                                                                  .brand!
                                                                  .isNotEmpty
                                                              ? catalog.brand!
                                                                    .substring(
                                                                      0,
                                                                      min(
                                                                        2,
                                                                        catalog
                                                                            .brand!
                                                                            .length,
                                                                      ),
                                                                    )
                                                                    .toUpperCase()
                                                              : '?',
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: context
                                                                .colors
                                                                .textMuted,
                                                          ),
                                                        ),
                                                      ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      catalog.brand!,
                                                      style: TextStyle(
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: context
                                                            .colors
                                                            .textPrimary,
                                                      ),
                                                    ),
                                                    Text(
                                                      '${catalog.total} '
                                                      '${_pluralItems(catalog.total)}',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: context
                                                            .colors
                                                            .textMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (brandId != null)
                                                GestureDetector(
                                                  onTap: () => favProvider
                                                      .toggle(brandId!),
                                                  child: Container(
                                                    width: 36,
                                                    height: 36,
                                                    decoration: BoxDecoration(
                                                      color: isFav
                                                          ? context
                                                                .colors
                                                                .brandLight
                                                          : context
                                                                .colors
                                                                .surfaceAlt,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child:
                                                        favProvider.isLoading(
                                                          brandId,
                                                        )
                                                        ? SizedBox(
                                                            width: 16,
                                                            height: 16,
                                                            child:
                                                                CircularProgressIndicator(
                                                                  strokeWidth:
                                                                      2,
                                                                  color: context
                                                                      .colors
                                                                      .brand,
                                                                ),
                                                          )
                                                        : Icon(
                                                            isFav
                                                                ? Icons.favorite
                                                                : Icons
                                                                      .favorite_border,
                                                            size: 18,
                                                            color: isFav
                                                                ? context
                                                                      .colors
                                                                      .brand
                                                                : context
                                                                      .colors
                                                                      .textDisabled,
                                                          ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const SliverToBoxAdapter(
                                    child: SizedBox(height: 8),
                                  ),
                                ],
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      physics: const ClampingScrollPhysics(),
                                      child: Row(
                                        children: [
                                          _buildFilterChip(
                                            'Цена',
                                            catalog.priceFrom != null ||
                                                catalog.priceTo != null,
                                            _showPriceSheet,
                                          ),
                                          const SizedBox(width: 8),
                                          if (!hasBrand) ...[
                                            _buildFilterChip(
                                              'Бренд',
                                              catalog.brand != null,
                                              _showBrandSheet,
                                            ),
                                            const SizedBox(width: 8),
                                          ],
                                          _buildFilterChip(
                                            'Цвет',
                                            catalog.color != null,
                                            _showColorSheet,
                                          ),
                                          const SizedBox(width: 8),
                                          _buildFilterChip(
                                            'Категория',
                                            catalog.categoryId != null,
                                            _showCategorySheet,
                                          ),
                                          const SizedBox(width: 8),
                                          _buildFilterChip(
                                            'Наличие',
                                            catalog.stock != 'all',
                                            _showStockSheet,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (catalog.products.isEmpty &&
                                    !catalog.isLoading)
                                  SliverFillRemaining(
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.inventory_2_outlined,
                                            size: 64,
                                            color: context.colors.border,
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'Товары не найдены',
                                            style: TextStyle(
                                              color: context.colors.textMuted,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Попробуйте изменить фильтры',
                                            style: TextStyle(
                                              color:
                                                  context.colors.textDisabled,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                else ...[
                                  SliverGrid(
                                    gridDelegate:
                                        const AdaptiveProductGridDelegate(),
                                    delegate: SliverChildBuilderDelegate(
                                      (ctx, index) {
                                        if (index >= catalog.products.length) {
                                          if (!catalog.hasMore) return null;
                                          return const ProductCardSkeleton();
                                        }
                                        return ProductCard(
                                          product: catalog.products[index],
                                        );
                                      },
                                      childCount:
                                          catalog.products.length +
                                          (catalog.hasMore ? 4 : 0),
                                    ),
                                  ),
                                  if (!catalog.hasMore &&
                                      catalog.products.isNotEmpty) ...[
                                    SliverToBoxAdapter(
                                      child: Container(
                                        color: Colors.transparent,
                                        padding: const EdgeInsets.fromLTRB(
                                          16,
                                          24,
                                          16,
                                          12,
                                        ),
                                        child: Text(
                                          'Смотрите также',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: context.colors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SliverGrid(
                                      gridDelegate:
                                          const AdaptiveProductGridDelegate(),
                                      delegate: SliverChildBuilderDelegate(
                                        (ctx, index) {
                                          if (index >= _alsoProducts.length) {
                                            if (!_alsoHasMore &&
                                                !_alsoLoading) {
                                              return null;
                                            }
                                            return const ProductCardSkeleton();
                                          }
                                          return ProductCard(
                                            product: _alsoProducts[index],
                                          );
                                        },
                                        childCount:
                                            _alsoProducts.length +
                                            (_alsoHasMore || _alsoLoading
                                                ? 4
                                                : 0),
                                      ),
                                    ),
                                  ],
                                ],
                                SliverToBoxAdapter(
                                  child: SizedBox(height: 100 + bottomPadding),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    bottom: bottomPadding + 20,
                    right: 40,
                    child: ScrollToTopButton(
                      scrollController: _scrollController,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isActive, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? context.colors.brand : context.colors.surfaceAlt,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? context.colors.brand : context.colors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: isActive ? Colors.white : context.colors.textSecondary,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isActive ? Icons.close : Icons.keyboard_arrow_down,
                size: 16,
                color: isActive ? Colors.white : context.colors.textMuted,
              ),
            ],
          ),
        ),
      );
}

class _CategorySheetContent extends StatefulWidget {
  const _CategorySheetContent({
    required this.currentCategoryId,
    required this.allCategories,
    required this.onSelect,
  });
  final int? currentCategoryId;
  final List<Category> allCategories;
  final void Function(int?) onSelect;

  @override
  State<_CategorySheetContent> createState() => _CategorySheetContentState();
}

class _CategorySheetContentState extends State<_CategorySheetContent> {
  static const _logTag = 'CategorySheet';

  final TextEditingController _searchController = TextEditingController();
  final Map<int, List<Category>> _subcategoriesCache = {};
  final Map<int, bool> _loadingSubcategories = {};
  List<Category> _filteredCategories = [];
  final Map<int, bool> _expandedCategories = {};

  @override
  void initState() {
    super.initState();
    _filteredCategories = widget.allCategories;
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredCategories = widget.allCategories;
      } else {
        _filteredCategories = widget.allCategories
            .where((cat) => cat.name.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  Future<void> _toggleExpand(int parentId) async {
    if (_subcategoriesCache.containsKey(parentId)) {
      setState(() {
        _expandedCategories[parentId] =
            !(_expandedCategories[parentId] ?? false);
      });
      return;
    }

    setState(() => _loadingSubcategories[parentId] = true);

    final result = await ApiService.get(
      '/api/mobile-menu/subcategories?parent_id=$parentId',
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'toggleExpand($parentId) failed: ${result.errorOrNull?.message}',
      );
      setState(() => _loadingSubcategories[parentId] = false);
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() => _loadingSubcategories[parentId] = false);
      return;
    }

    final subJson =
        asList<Map<String, dynamic>>(asMap(data)?['subcategories']) ?? [];

    setState(() {
      _subcategoriesCache[parentId] = subJson
          .whereType<Map<String, dynamic>>()
          .map(Category.fromJson)
          .toList();
      _expandedCategories[parentId] = true;
      _loadingSubcategories[parentId] = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: ColoredBox(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: () {},
          child: DraggableScrollableSheet(
            initialChildSize: 0.75,
            minChildSize: 0.4,
            maxChildSize: 0.95,
            builder: (ctx, scrollController) => Container(
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Column(
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: context.colors.border,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Категория',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: context.colors.surfaceAlt,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Поиск категорий...',
                              hintStyle: TextStyle(
                                color: context.colors.textDisabled,
                                fontSize: 15,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: context.colors.textDisabled,
                                size: 22,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                            style: TextStyle(
                              fontSize: 15,
                              color: context.colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _filteredCategories.isEmpty
                        ? Center(
                            child: Text(
                              'Категории не найдены',
                              style: TextStyle(color: context.colors.textMuted),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: _filteredCategories.length + 1,
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                final isSelected =
                                    widget.currentCategoryId == null;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: ListTile(
                                      leading: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? context.colors.brand
                                              : context.colors.surfaceAlt,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.grid_view,
                                          size: 20,
                                          color: isSelected
                                              ? Colors.white
                                              : context.colors.textMuted,
                                        ),
                                      ),
                                      title: Text(
                                        'Все категории',
                                        style: TextStyle(
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          fontSize: 15,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      trailing: isSelected
                                          ? Icon(
                                              Icons.check,
                                              color: context.colors.brand,
                                            )
                                          : null,
                                      onTap: () => widget.onSelect(null),
                                    ),
                                  ),
                                );
                              }

                              final parent = _filteredCategories[index - 1];
                              final isSelected =
                                  widget.currentCategoryId == parent.id;
                              final isExpanded =
                                  _expandedCategories[parent.id] ?? false;
                              final isLoading =
                                  _loadingSubcategories[parent.id] ?? false;
                              final subs = _subcategoriesCache[parent.id];

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Material(
                                    color: Colors.transparent,
                                    child: ListTile(
                                      leading: _buildLeading(
                                        parent,
                                        isSelected,
                                      ),
                                      title: Text(
                                        parent.name,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? context.colors.brand
                                              : context.colors.textPrimary,
                                        ),
                                      ),
                                      trailing: isLoading
                                          ? SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: context.colors.brand,
                                              ),
                                            )
                                          : Icon(
                                              isExpanded
                                                  ? Icons.keyboard_arrow_up
                                                  : Icons.keyboard_arrow_down,
                                              size: 20,
                                              color:
                                                  context.colors.textDisabled,
                                            ),
                                      onTap: () {
                                        if (isSelected) {
                                          widget.onSelect(null);
                                        } else {
                                          widget.onSelect(parent.id);
                                        }
                                      },
                                    ),
                                  ),
                                  if (isSelected && !isExpanded && !isLoading)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: 52,
                                        bottom: 4,
                                      ),
                                      child: GestureDetector(
                                        onTap: () => _toggleExpand(parent.id),
                                        child: Text(
                                          'Показать подкатегории',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: context.colors.brand
                                                .withValues(alpha: 0.7),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (isExpanded && subs != null)
                                    ...subs.map((sub) {
                                      final isSubSelected =
                                          widget.currentCategoryId == sub.id;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          left: 16,
                                        ),
                                        child: Material(
                                          color: Colors.transparent,
                                          child: ListTile(
                                            dense: true,
                                            leading: _buildSmallLeading(sub),
                                            title: Text(
                                              sub.name,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: isSubSelected
                                                    ? FontWeight.w600
                                                    : FontWeight.w400,
                                                color: isSubSelected
                                                    ? context.colors.brand
                                                    : context
                                                          .colors
                                                          .textPrimary,
                                              ),
                                            ),
                                            trailing: isSubSelected
                                                ? Icon(
                                                    Icons.check,
                                                    color: context.colors.brand,
                                                    size: 18,
                                                  )
                                                : null,
                                            onTap: () =>
                                                widget.onSelect(sub.id),
                                          ),
                                        ),
                                      );
                                    }),
                                  const SizedBox(height: 4),
                                ],
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeading(Category cat, bool isSelected) {
    final url = (cat.iconUrl != null && cat.iconUrl!.isNotEmpty)
        ? cat.iconUrl
        : cat.imageUrl;
    if (url != null && url.isNotEmpty) {
      return ImageLoader(
        imageUrl: url,
        width: 36,
        height: 36,
        borderRadius: 10,
        errorIcon: Icons.category,
        errorIconSize: 15,
      );
    }
    return _buildDefaultLeading(cat.name, isSelected);
  }

  Widget _buildSmallLeading(Category cat) {
    final url = (cat.iconUrl != null && cat.iconUrl!.isNotEmpty)
        ? cat.iconUrl
        : cat.imageUrl;
    if (url != null && url.isNotEmpty) {
      return ImageLoader(
        imageUrl: url,
        width: 32,
        height: 32,
        borderRadius: 8,
        errorIcon: Icons.category,
        errorIconSize: 13,
      );
    }
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          cat.name.isNotEmpty ? cat.name[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.colors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultLeading(String name, bool isSelected) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: isSelected ? context.colors.brand : context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : context.colors.textMuted,
          ),
        ),
      ),
    );
  }
}
