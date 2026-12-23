// lib/screens/catalog/search_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/scroll_utils.dart';
import 'package:beauty_rosha/models/brand.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/catalog/catalog_screen.dart';
import 'package:beauty_rosha/screens/catalog/widgets/brand_sheet.dart';
import 'package:beauty_rosha/screens/catalog/widgets/price_sheet.dart';
import 'package:beauty_rosha/screens/catalog/widgets/stock_sheet.dart';
import 'package:beauty_rosha/screens/catalog/widgets/suggestion_item.dart';
import 'package:beauty_rosha/screens/service/service_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/catalog_service.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/services/search_service.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Экран поиска (результаты, подсказки).
class SearchScreen extends StatefulWidget {
  /// Создаёт экран.
  const SearchScreen({
    super.key,
    this.initialQuery,
    this.initialBrand,
    this.lastQuery,
  });

  /// Начальный запрос.
  final String? initialQuery;

  /// Начальный бренд.
  final String? initialBrand;

  /// Последний запрос.
  final String? lastQuery;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _logTag = 'SearchScreen';

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _searchFocus = FocusNode();
  final TextEditingController _priceFromController = TextEditingController();
  final TextEditingController _priceToController = TextEditingController();

  Timer? _debounceTimer;
  bool _isSearching = false;
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  String _query = '';

  List<Product> _products = [];
  int _total = 0;

  List<Map<String, dynamic>> _suggestions = [];
  List<String> _history = [];
  List<dynamic> _popular = [];

  final String _sort = 'popular';
  String? _brand;
  String? _color;
  double? _priceFrom;
  double? _priceTo;
  String _stock = 'in_stock';
  List<Brand> _brandsList = [];

  List<Product> _alsoProducts = [];
  bool _alsoLoading = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    if (widget.initialBrand != null) {
      _brand = widget.initialBrand;
    }
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _searchController.text = widget.initialQuery!;
      _performSearch(widget.initialQuery!);
    } else if (widget.lastQuery != null && widget.lastQuery!.isNotEmpty) {
      _searchController.text = widget.lastQuery!;
      _onSearchChanged(widget.lastQuery!); // подсказки, не результаты
    }
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocus.requestFocus();
    });
  }

  Future<void> _loadInitialData() async {
    final data = await SearchService.getSuggestions('', brand: _brand);
    if (!mounted) return;
    setState(() {
      _popular = asList<Map<String, dynamic>>(data['popular']) ?? [];
      _history = asList<String>(data['history']) ?? [];
    });
  }

  Future<void> _loadBrands() async {
    final brandsFromResults = <String>{};
    for (final p in _products) {
      if (p.brand != null && p.brand!.isNotEmpty) {
        brandsFromResults.add(p.brand!);
      }
    }

    try {
      final allBrands = await CatalogService.getBrandsList();
      if (!mounted) return;
      setState(() {
        _brandsList = brandsFromResults.isNotEmpty
            ? allBrands
                  .where((b) => brandsFromResults.contains(b.name))
                  .toList()
            : allBrands;
      });
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'loadBrands failed', e);
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position.pixels;
    final max = _scrollController.position.maxScrollExtent;

    if (pos >= max - 400) {
      if (_hasMore && !_isLoading) {
        _loadMore();
      } else if (!_hasMore && !_alsoLoading) {
        _loadAlsoProducts();
      }
    }
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    if (value.length < 2) {
      _loadInitialData();
      setState(() {
        _suggestions = [];
        _products = [];
        _total = 0;
        _isSearching = false;
      });
      return;
    }
    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      final data = await SearchService.getSuggestions(value, brand: _brand);
      if (!mounted) return;
      if (_searchController.text != value) return;
      setState(() {
        _isSearching = false; // Ozon-fix: при вводе — подсказки, не результаты
        _suggestions = asList<Map<String, dynamic>>(data['suggestions']) ?? [];
        _history = asList<String>(data['history']) ?? [];
        _popular = asList<Map<String, dynamic>>(data['popular']) ?? [];
      });
      _checkFavoriteBrands(data);
    });
  }

  void _checkFavoriteBrands(dynamic data) {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;

    final brands = asList<dynamic>(asMap(data)?['brands']) ?? [];
    final brandIds = <int>[];
    for (final b in brands) {
      final bMap = asMap(b) ?? const <String, dynamic>{};
      final id = bMap['brand_id'];
      if (id is int && id > 0) {
        brandIds.add(id);
      }
    }
    if (brandIds.isNotEmpty) {
      context.read<FavoriteBrandsProvider>().checkBatch(brandIds);
    }
  }

  void _performSearch(String query) {
    if (query.length < 2) return;
    _searchFocus.unfocus();
    setState(() {
      _query = query;
      _isSearching = true;
      _isLoading = true;
      _page = 1;
      _hasMore = true;
      _products = [];
      _suggestions = [];
      _brandsList = [];
      _alsoProducts = [];
    });
    _search();
  }

  Future<void> _search() async {
    if (_isLoading && _page > 1) return;
    if (!_hasMore && _page > 1) return;
    setState(() => _isLoading = true);

    try {
      final data = await SearchService.search(
        _query,
        page: _page,
        sort: _sort,
        brand: _brand,
        color: _color,
        priceFrom: _priceFrom,
        priceTo: _priceTo,
        stock: _stock,
      );

      final productsRaw = data['products'];
      final products = productsRaw is List
          ? productsRaw
                .whereType<Map<String, dynamic>>()
                .map(Product.fromJson)
                .toList()
          : <Product>[];

      if (!mounted) return;

      setState(() {
        if (_page == 1) {
          _products = products;
          _loadBrands();
        } else {
          _products.addAll(products);
        }
        _total = asInt(data['total']) ?? 0;
        // Страница полная -> есть следующая; неполная -> последняя.
        // total может не совпадать — не опираемся на него
        _hasMore = products.length >= 24;
        _isLoading = false;
        if (_hasMore) _page++;
      });

      if (!_hasMore && _alsoProducts.isEmpty && !_alsoLoading) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _loadAlsoProducts(),
        );
      }

      final ids = _products.map((p) => p.id).toList();
      if (ids.isNotEmpty) {
        unawaited(context.read<WishlistProvider>().checkBatch(ids));
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'search failed', e);
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _loadMore() {
    if (_isLoading || !_hasMore) return;
    _search();
  }

  Future<void> _loadAlsoProducts() async {
    if (_alsoLoading) return;
    _alsoLoading = true;

    try {
      final result = await ApiService.get(
        '/api/recommendations/popular?limit=24',
      );

      if (!mounted) {
        _alsoLoading = false;
        return;
      }

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'loadAlsoProducts failed: ${result.errorOrNull?.message}',
        );
        return;
      }

      final data = result.valueOrNull?['data'];
      if (data is! Map) {
        return;
      }

      final productsRaw = data['products'];
      final products = productsRaw is List
          ? productsRaw
                .whereType<Map<String, dynamic>>()
                .map(Product.fromJson)
                .toList()
          : <Product>[];

      // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
      products.shuffle();

      if (!mounted) {
        return;
      }

      setState(() {
        _alsoProducts.addAll(products);
      });

      final ids = products.map((p) => p.id).toList();
      if (ids.isNotEmpty) {
        unawaited(context.read<WishlistProvider>().checkBatch(ids));
      }
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'loadAlsoProducts error', e, st);
    } finally {
      _alsoLoading = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  void _scrollToTop() => scrollToTop(_scrollController);

  void _showPriceSheet() {
    PriceSheet.show(
      context,
      priceFrom: _priceFrom,
      priceTo: _priceTo,
      hasActive: _priceFrom != null || _priceTo != null,
      onApply: (from, to) {
        setState(() {
          _priceFrom = from;
          _priceTo = to;
          _page = 1;
          _hasMore = true;
          _products = [];
          _alsoProducts = [];
        });
        _search();
        _scrollToTop();
      },
    );
  }

  void _showBrandSheet() {
    BrandSheet.show(
      context,
      brands: _brandsList,
      selectedBrand: _brand,
      onSelect: (brand) {
        setState(() {
          _brand = brand;
          _page = 1;
          _hasMore = true;
          _products = [];
          _alsoProducts = [];
        });
        _search();
        _scrollToTop();
      },
    );
  }

  void _showStockSheet() {
    unawaited(
      StockSheet.show(
        context,
        currentStock: _stock,
        onSelect: (value) {
          setState(() {
            _stock = value;
            _page = 1;
            _hasMore = true;
            _products = [];
            _alsoProducts = [];
          });
          _search();
          _scrollToTop();
        },
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _searchFocus.dispose();
    _debounceTimer?.cancel();
    _priceFromController.dispose();
    _priceToController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: context.colors.surface,
      // Ozon-fix: без AppBar (как WB) — только строка поиска сверху.
      // Стрелка «назад» и «Поиск» убраны, actions (сортировка/фильтры)
      // перенесены в строку поиска (справа).
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                decoration: BoxDecoration(color: context.colors.brand),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 50,
                            decoration: BoxDecoration(
                              color: context.colors.surface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextField(
                              controller: _searchController,
                              focusNode: _searchFocus,
                              autofocus: true,
                              onChanged: _onSearchChanged,
                              onSubmitted: _performSearch,
                              style: TextStyle(
                                color: context.colors.textPrimary,
                                fontSize: 18,
                              ),
                              textAlignVertical: TextAlignVertical.center,
                              decoration: InputDecoration(
                                hintText: 'Поиск по товарам...',
                                hintStyle: TextStyle(
                                  color: context.colors.textDisabled,
                                  fontSize: 15,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                prefixIcon: Icon(
                                  Icons.search,
                                  color: context.colors.textMuted,
                                  size: 22,
                                ),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? GestureDetector(
                                        onTap: () {
                                          _searchController.clear();
                                          _onSearchChanged('');
                                        },
                                        child: Icon(
                                          Icons.close,
                                          color: context.colors.textMuted,
                                          size: 20,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                        // Ozon-fix: кнопка «Отменить» (справа, как WB)
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          child: const Text(
                            'Отменить',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _isSearching ? _buildResults() : _buildSuggestions(),
              ),
            ],
          ),
          Positioned(
            bottom: bottomPadding + 20,
            right: 40,
            child: ScrollToTopButton(scrollController: _scrollController),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(
    String label, {
    bool isHistory = false,
    bool isPopular = false,
  }) {
    return GestureDetector(
      onTap: () {
        HapticService.selection();
        _searchController.text = label;
        _performSearch(label);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isPopular
              ? context.colors.warning.withValues(alpha: 0.15)
              : context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isPopular ? context.colors.warning : context.colors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: isPopular
                ? context.colors.warning
                : context.colors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? context.colors.brand : context.colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? context.colors.brand : context.colors.border,
            width: isActive ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : context.colors.textSecondary,
              ),
            ),
            if (isActive) ...[
              const SizedBox(width: 4),
              const Icon(Icons.close, size: 14, color: Colors.white),
            ],
          ],
        ),
      ),
    );
  }

  /// Открывает внутреннюю страницу приложения по URL из подсказки
  void _openPageSuggestion(String url) {
    switch (url) {
      case '/service':
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const ServiceScreen()),
        );
        return;
      default:
        _searchFocus.unfocus();
        return;
    }
  }

  Widget _buildSuggestions() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 100),
      children: [
        if (_popular.isNotEmpty || _history.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Часто ищут',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      ..._history
                          .take(5)
                          .map(
                            (q) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _buildChip(q, isHistory: true),
                            ),
                          ),
                      ..._popular
                          .take(8)
                          .map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _buildChip(
                                p is String
                                    ? p
                                    : asString(asMap(p)?['query']) ?? '',
                                isPopular: true,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_suggestions.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Подсказки',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.colors.textMuted,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Consumer<FavoriteBrandsProvider>(
            builder: (context, favProvider, _) {
              return Column(
                children: _suggestions
                    .map<Widget>(
                      (Map<String, dynamic> s) => SuggestionItem(
                        suggestion: s,
                        isFavorite:
                            (asInt(s['brand_id']) ?? 0) > 0 &&
                            favProvider.isFavorite(asInt(s['brand_id']) ?? 0),
                        isFavoriteLoading:
                            (asInt(s['brand_id']) ?? 0) > 0 &&
                            favProvider.isLoading(asInt(s['brand_id']) ?? 0),
                        onTapBrand: (brand) => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => CatalogScreen(initialBrand: brand),
                          ),
                        ),
                        onTapPage: _openPageSuggestion,
                        onTapQuery: (text) {
                          _searchController.text = text;
                          _performSearch(text);
                        },
                        onToggleFavorite: favProvider.toggle,
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildResults() {
    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        if (_popular.isNotEmpty || _history.isNotEmpty)
          SliverToBoxAdapter(
            child: ColoredBox(
              color: Colors.transparent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Text(
                      'Часто ищут',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.colors.textMuted,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        ..._history
                            .take(5)
                            .map(
                              (q) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _buildChip(q, isHistory: true),
                              ),
                            ),
                        ..._popular
                            .take(8)
                            .map(
                              (p) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _buildChip(
                                  p is String
                                      ? p
                                      : asString(asMap(p)?['query']) ?? '',
                                  isPopular: true,
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Container(
            color: Colors.transparent,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Фильтры',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildFilterChip(
                        'Цена',
                        _priceFrom != null || _priceTo != null,
                        _showPriceSheet,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Бренд',
                        _brand != null,
                        _showBrandSheet,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        'Наличие',
                        _stock != 'all',
                        _showStockSheet,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$_total товаров',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_isLoading && _products.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: CircularProgressIndicator(color: context.colors.brand),
            ),
          )
        else if (_products.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: Text(
                'Ничего не найдено',
                style: TextStyle(color: context.colors.textMuted),
              ),
            ),
          )
        else ...[
          SliverGrid(
            gridDelegate: const AdaptiveProductGridDelegate(),
            delegate: SliverChildBuilderDelegate((ctx, index) {
              if (index >= _products.length) {
                return const ProductCardSkeleton();
              }
              return ProductCard(
                product: _products[index],
                searchQuery: _query,
                searchPosition: index + 1,
              );
            }, childCount: _products.length + (_hasMore ? 4 : 0)),
          ),
          if (!_hasMore && _products.isNotEmpty)
            SliverToBoxAdapter(
              child: ColoredBox(
                color: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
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
            ),
          if (!_hasMore)
            SliverGrid(
              gridDelegate: const AdaptiveProductGridDelegate(),
              delegate: SliverChildBuilderDelegate((ctx, index) {
                if (index >= _alsoProducts.length) {
                  _loadAlsoProducts();
                  return const ProductCardSkeleton();
                }
                return ProductCard(product: _alsoProducts[index]);
              }, childCount: _alsoProducts.length + (_alsoLoading ? 4 : 0)),
            ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}
