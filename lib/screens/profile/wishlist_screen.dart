import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/profile/widgets/wishlist_empty_view.dart';
import 'package:beauty_rosha/screens/profile/widgets/wishlist_filter_bar.dart';
import 'package:beauty_rosha/screens/profile/widgets/wishlist_header.dart';
import 'package:beauty_rosha/screens/profile/widgets/wishlist_search_field.dart';
import 'package:beauty_rosha/screens/profile/widgets/wishlist_sort_sheet.dart';
import 'package:beauty_rosha/services/wishlist_service.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Экран избранного (товары).
class WishlistScreen extends StatefulWidget {
  /// Создаёт экран.
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  static const _logTag = 'WishlistScreen';

  List<Product> _products = [];
  bool _isLoading = true;
  bool _hasMore = true;
  int _page = 1;
  bool _initialLoad = true;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  String _sort = 'date_desc';
  bool _inStock = false;

  final List<Map<String, String>> _sortOptions = [
    {'key': 'date_desc', 'label': 'По дате добавления'},
    {'key': 'date_asc', 'label': 'Сначала старые'},
    {'key': 'price_asc', 'label': 'По возрастанию цены'},
    {'key': 'price_desc', 'label': 'По убыванию цены'},
    {'key': 'in_stock', 'label': 'Сначала в наличии'},
    {'key': 'out_of_stock', 'label': 'Сначала не в наличии'},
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
      _products = [];
    }
    setState(() => _isLoading = true);

    final result = await WishlistService.getItems(
      page: _page,
      search: _searchController.text.isNotEmpty ? _searchController.text : null,
      sort: _sort,
      inStock: _inStock,
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadItems(page=$_page) failed: ${result.errorOrNull?.message}',
      );
      setState(() {
        _isLoading = false;
        _initialLoad = false;
      });
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() {
        _isLoading = false;
        _initialLoad = false;
      });
      return;
    }

    final itemsRaw = data['items'];
    final items = itemsRaw is List
        ? itemsRaw.whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];

    final products = items
        .map(
          (item) => Product.fromJson({
            ...Map<String, dynamic>.from(item),
            'brand': item['brand'] ?? '',
            'gallery': <dynamic>[],
          }),
        )
        .toList();

    setState(() {
      if (_page == 1) {
        _products = products;
      } else {
        _products.addAll(products);
      }
      _hasMore = asBool(data['has_more']) ?? false;
      if (_hasMore) _page++;
      _isLoading = false;
      _initialLoad = false;
    });

    final wishlistProvider = context.read<WishlistProvider>();
    for (final p in products) {
      wishlistProvider.setInWishlist(p.id, value: true);
    }
  }

  String _sortLabel() => _sortOptions.firstWhere(
    (s) => s['key'] == _sort,
    orElse: () => _sortOptions[0],
  )['label']!;

  void _showSortSheet() {
    showWishlistSortSheet(
      context: context,
      currentSort: _sort,
      options: _sortOptions,
      onSelected: (key) {
        setState(() => _sort = key);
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
            child: Column(
              children: [
                SizedBox(height: topPadding + 48),
                Expanded(
                  child: _isLoading && _products.isEmpty
                      ? Center(
                          child: CircularProgressIndicator(
                            color: context.colors.brand,
                          ),
                        )
                      : _products.isEmpty
                      ? WishlistEmptyView(
                          searchController: _searchController,
                          onRefresh: () => _loadItems(refresh: true),
                        )
                      : CustomScrollView(
                          controller: _scrollController,
                          slivers: [
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 20),
                            ),
                            SliverToBoxAdapter(
                              child: WishlistSearchField(
                                controller: _searchController,
                                onRefresh: () => _loadItems(refresh: true),
                              ),
                            ),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 10),
                            ),
                            SliverToBoxAdapter(
                              child: WishlistFilterBar(
                                sortLabel: _sortLabel(),
                                inStock: _inStock,
                                onSortTap: _showSortSheet,
                                onInStockToggle: () {
                                  setState(() => _inStock = !_inStock);
                                  _loadItems(refresh: true);
                                },
                              ),
                            ),
                            SliverPadding(
                              padding: EdgeInsets.only(
                                bottom: 100 + bottomPadding,
                              ),
                              sliver: SliverGrid(
                                gridDelegate:
                                    const AdaptiveProductGridDelegate(),
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    if (index >= _products.length) {
                                      return const ProductCardSkeleton();
                                    }
                                    return ProductCard(
                                      product: _products[index],
                                    );
                                  },
                                  childCount:
                                      _products.length + (_isLoading ? 4 : 0),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: WishlistHeader(
              topPadding: topPadding,
              itemCount: _products.length,
              onBack: () => Navigator.pop(context),
            ),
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
