// lib/screens/profile/purchases_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/screens/profile/purchases_filter_sheets.dart';
import 'package:beauty_rosha/screens/profile/reviews_screen.dart';
import 'package:beauty_rosha/screens/profile/widgets/purchases_content.dart';
import 'package:beauty_rosha/screens/profile/widgets/purchases_header.dart';
import 'package:beauty_rosha/services/purchase_service.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:material_ui/material_ui.dart';

/// История покупок (онлайн + офлайн).
class PurchasesScreen extends StatefulWidget {
  /// Создаёт экран.
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  List<PurchasedProduct> _items = [];
  bool _isLoading = true;
  bool _hasMore = true;
  int _page = 1;
  bool _initialLoad = true;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  String _sort = 'date_desc';
  final String _hasReview = 'all';
  String _stock = 'all';
  String? _brand;
  PurchaseStats? _stats;

  final List<Map<String, String>> _sortOptions = [
    {'key': 'date_desc', 'label': 'По дате покупки'},
    {'key': 'date_asc', 'label': 'Сначала старые'},
    {'key': 'price_asc', 'label': 'По возрастанию цены'},
    {'key': 'price_desc', 'label': 'По убыванию цены'},
    {'key': 'rating', 'label': 'По вашей оценке'},
  ];

  @override
  void initState() {
    super.initState();
    _loadItems();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadItems();
    }
  }

  Future<void> _loadItems({bool refresh = false}) async {
    if (!_initialLoad && (!_hasMore || _isLoading)) return;
    if (refresh) {
      _page = 1;
      _hasMore = true;
      _initialLoad = true;
      _items = [];
    }
    setState(() => _isLoading = true);
    try {
      final response = await PurchaseService.getItems(
        page: _page,
        sort: _sort,
        hasReview: _hasReview,
        inStock: _stock == 'in_stock',
        brand: _brand,
        search: _searchController.text.isNotEmpty
            ? _searchController.text
            : null,
      );
      if (!mounted) return;
      setState(() {
        if (_page == 1) {
          _items = response.items;
        } else {
          _items.addAll(response.items);
        }
        _hasMore = response.hasMore;
        _stats = response.stats;
        if (_hasMore) _page++;
        _isLoading = false;
        _initialLoad = false;
      });
    } on Exception catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _initialLoad = false;
        });
      }
    }
  }

  String _sortLabel() => _sortOptions.firstWhere(
    (s) => s['key'] == _sort,
    orElse: () => _sortOptions[0],
  )['label']!;

  String _stockLabel() {
    switch (_stock) {
      case 'in_stock':
        return 'В наличии';
      case 'out_of_stock':
        return 'Не в наличии';
      default:
        return 'Все';
    }
  }

  void _resetAndLoad() {
    _initialLoad = true;
    _hasMore = true;
    _loadItems(refresh: true);
  }

  void _onSearchEmpty() => _resetAndLoad();

  void _onClearSearch() {
    _searchController.clear();
    _resetAndLoad();
  }

  void _showSortSheet() {
    showPurchasesSortSheet(
      context: context,
      sortOptions: _sortOptions,
      selectedSort: _sort,
      onSelected: (key) {
        setState(() => _sort = key);
        _loadItems(refresh: true);
      },
    );
  }

  void _showStockSheet() {
    showPurchasesStockSheet(
      context: context,
      selectedStock: _stock,
      onSelected: (key) {
        setState(() => _stock = key);
        _loadItems(refresh: true);
      },
    );
  }

  Future<void> _showBrandSheet() async {
    final brands = await PurchaseService.getBrandsWithLogos();
    if (!mounted) return;

    showPurchasesBrandSheet(
      context: context,
      brands: brands,
      selectedBrand: _brand,
      onSelected: (brand) {
        setState(() {
          _brand = brand;
          _initialLoad = true;
          _hasMore = true;
        });
        _loadItems(refresh: true);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: context.colors.surfaceAlt,
      body: Stack(
        children: [
          Positioned.fill(
            child: PurchasesContent(
              topPadding: topPadding,
              bottomPadding: bottomPadding,
              scrollController: _scrollController,
              searchController: _searchController,
              stats: _stats,
              isLoading: _isLoading,
              items: _items,
              sortLabel: _sortLabel(),
              stockLabel: _stockLabel(),
              brand: _brand,
              onSubmittedSearch: _resetAndLoad,
              onSearchEmpty: _onSearchEmpty,
              onClearSearch: _onClearSearch,
              onOpenRated: () =>
                  MainShell.push<void>(context, const ReviewsScreen()),
              onOpenUnrated: () => MainShell.push<void>(
                context,
                const ReviewsScreen(initialTab: 1),
              ),
              onShowSortSheet: _showSortSheet,
              onShowStockSheet: _showStockSheet,
              onShowBrandSheet: _showBrandSheet,
              onOpenProduct: (slug) => MainShell.push<void>(
                context,
                ProductDetailScreen(slug: slug),
              ),
            ),
          ),
          PurchasesHeader(topPadding: topPadding, count: _items.length),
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
