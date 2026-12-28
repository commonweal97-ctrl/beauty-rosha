// lib/screens/catalog/search_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/scroll_utils.dart';
import 'package:beauty_rosha/models/brand.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/catalog/widgets/brand_sheet.dart';
import 'package:beauty_rosha/screens/catalog/widgets/price_sheet.dart';
import 'package:beauty_rosha/screens/catalog/widgets/search_header.dart';
import 'package:beauty_rosha/screens/catalog/widgets/search_results_view.dart';
import 'package:beauty_rosha/screens/catalog/widgets/search_suggestions_view.dart';
import 'package:beauty_rosha/screens/catalog/widgets/stock_sheet.dart';
import 'package:beauty_rosha/screens/service/service_screen.dart';
import 'package:beauty_rosha/services/catalog_service.dart';
import 'package:beauty_rosha/services/recommendation_service.dart';
import 'package:beauty_rosha/services/search_service.dart';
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

  void _onQueryTap(String text) {
    _searchController.text = text;
    _performSearch(text);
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
      final result = await RecommendationService.getPopularRecommendations();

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
      final products =
          (productsRaw is List
                ? productsRaw
                      .whereType<Map<String, dynamic>>()
                      .map(Product.fromJson)
                      .toList()
                : <Product>[])
            ..shuffle();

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
              SearchHeader(
                searchController: _searchController,
                searchFocus: _searchFocus,
                onChanged: _onSearchChanged,
                onSubmitted: _performSearch,
              ),
              Expanded(
                child: _isSearching
                    ? SearchResultsView(
                        products: _products,
                        alsoProducts: _alsoProducts,
                        isLoading: _isLoading,
                        hasMore: _hasMore,
                        alsoLoading: _alsoLoading,
                        query: _query,
                        total: _total,
                        popular: _popular,
                        history: _history,
                        priceFrom: _priceFrom,
                        priceTo: _priceTo,
                        brand: _brand,
                        stock: _stock,
                        scrollController: _scrollController,
                        onQueryTap: _onQueryTap,
                        onPriceTap: _showPriceSheet,
                        onBrandTap: _showBrandSheet,
                        onStockTap: _showStockSheet,
                        onAlsoLoadMore: _loadAlsoProducts,
                      )
                    : SearchSuggestionsView(
                        popular: _popular,
                        history: _history,
                        suggestions: _suggestions,
                        onQueryTap: _onQueryTap,
                        onOpenPage: _openPageSuggestion,
                      ),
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
}
