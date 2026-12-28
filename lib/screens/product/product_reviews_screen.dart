// lib/screens/product/product_reviews_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/product/product_review_media.dart';
import 'package:beauty_rosha/screens/product/product_reviews_sort_sheet.dart';
import 'package:beauty_rosha/screens/product/widgets/product_review_card.dart';
import 'package:beauty_rosha/screens/product/widgets/product_review_media_section.dart';
import 'package:beauty_rosha/screens/product/widgets/product_reviews_header.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Экран отзывов о товаре.
class ProductReviewsScreen extends StatefulWidget {
  /// Создаёт экран.
  const ProductReviewsScreen({
    required this.productId,
    required this.productName,
    super.key,
    this.initialReviewCount = 0,
    this.averageRating = 0,
  });

  /// ID товара.
  final int productId;

  /// Название товара.
  final String productName;

  /// Начальное количество отзывов.
  final int initialReviewCount;

  /// Средний рейтинг.
  final double averageRating;

  @override
  State<ProductReviewsScreen> createState() => _ProductReviewsScreenState();
}

class _ProductReviewsScreenState extends State<ProductReviewsScreen> {
  static const _logTag = 'ProductReviewsScreen';

  List<Map<String, dynamic>> _reviews = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  int _totalReviews = 0;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  String _sort = 'newest';
  bool _onlyWithMedia = false;

  final List<Map<String, String>> _sortOptions = [
    {'key': 'newest', 'label': 'Новые'},
    {'key': 'oldest', 'label': 'Старые'},
    {'key': 'high_rating', 'label': 'С высокой оценкой'},
    {'key': 'low_rating', 'label': 'С низкой оценкой'},
  ];

  @override
  void initState() {
    super.initState();
    _loadReviews();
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
        _scrollController.position.maxScrollExtent - 300) {
      _loadReviews();
    }
  }

  Future<void> _loadReviews({bool refresh = false}) async {
    if (_isLoading) return;
    if (!_hasMore && !refresh) return;

    if (refresh) {
      _page = 1;
      _hasMore = true;
      _reviews = [];
    }

    setState(() => _isLoading = true);

    final queryParams = <String, dynamic>{
      'product_id': widget.productId.toString(),
      'page': _page.toString(),
      'limit': '20',
      'sort': _sort,
      'only_with_media': _onlyWithMedia ? '1' : '0',
    };

    if (_searchController.text.isNotEmpty) {
      queryParams['search'] = _searchController.text;
    }

    final result = await ApiService.get(
      '/api/reviews/product',
      queryParams: queryParams,
      forceRefresh: true,
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadReviews(page=$_page) failed: ${result.errorOrNull?.message}',
      );
      setState(() {
        _hasMore = false;
        _isLoading = false;
      });
      return;
    }

    final data = result.valueOrNull?['data'];

    var items = <Map<String, dynamic>>[];

    if (data is Map && data['reviews'] is List) {
      items = (data['reviews'] as List)
          .whereType<Map<String, dynamic>>()
          .toList();

      final total = data['total'];
      if (total is int) {
        _totalReviews = total;
      }
    } else if (data is List) {
      items = data.whereType<Map<String, dynamic>>().toList();
      _totalReviews = items.length;
    }

    setState(() {
      if (_page == 1) {
        _reviews = items;
      } else {
        _reviews.addAll(items);
      }
      _hasMore = asBool(asMap(data)?['has_more']) ?? (items.length >= 20);
      if (_hasMore) _page++;
      _isLoading = false;
    });
  }

  String _sortLabel() => _sortOptions.firstWhere(
    (s) => s['key'] == _sort,
    orElse: () => _sortOptions[0],
  )['label']!;

  String _pluralReviews(int n) {
    final m10 = n % 10;
    final m100 = n % 100;
    if (m10 == 1 && m100 != 11) return 'отзыв';
    if ([2, 3, 4].contains(m10) && ![12, 13, 14].contains(m100)) {
      return 'отзыва';
    }
    return 'отзывов';
  }

  void _showSortSheet() {
    showProductReviewsSortSheet(
      context,
      sortOptions: _sortOptions,
      selectedSort: _sort,
      onSelected: (sort) {
        setState(() => _sort = sort);
        _loadReviews(refresh: true);
      },
    );
  }

  void _openMedia(String mediaUrl, {required bool isVideo}) {
    openReviewMedia(context, _reviews, mediaUrl, isVideo: isVideo);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final reviewCount = _totalReviews > 0
        ? _totalReviews
        : widget.initialReviewCount;

    /// 🔥 AnnotatedRegion перебивает родительский экран и гарантирует,
    /// что иконки статус-бара будут тёмными на светлом фоне.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: isDark
            ? const Color(0xFF1E1E1E)
            : Colors.white,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: Column(
          children: [
            ProductReviewsHeader(
              countLabel: '$reviewCount ${_pluralReviews(reviewCount)}',
              searchController: _searchController,
              onSubmittedSearch: (_) => _loadReviews(refresh: true),
              onSearchChanged: (value) {
                if (value.isEmpty) _loadReviews(refresh: true);
              },
              onClearSearch: () {
                _searchController.clear();
                _loadReviews(refresh: true);
              },
              sortLabel: _sortLabel(),
              isSortActive: _sort != 'newest',
              onSortTap: _showSortSheet,
              onlyWithMedia: _onlyWithMedia,
              onOnlyWithMediaChanged: (value) {
                setState(() => _onlyWithMedia = value);
                _loadReviews(refresh: true);
              },
            ),
            ProductReviewMediaSection(
              reviews: _reviews,
              onOpenMedia: _openMedia,
            ),
            Expanded(
              child: _isLoading && _reviews.isEmpty
                  ? Center(
                      child: CircularProgressIndicator(
                        color: context.colors.brand,
                      ),
                    )
                  : _reviews.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star_border,
                            size: 64,
                            color: context.colors.border,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Отзывов пока нет',
                            style: TextStyle(
                              fontSize: 16,
                              color: context.colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Будьте первым, кто оставит отзыв',
                            style: TextStyle(
                              fontSize: 14,
                              color: context.colors.textDisabled,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _loadReviews(refresh: true),
                      color: context.colors.brand,
                      child: ListView.builder(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.only(bottom: 100 + bottomPadding),
                        itemCount: _reviews.length + (_hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= _reviews.length) {
                            return Padding(
                              padding: const EdgeInsets.all(20),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: context.colors.brand,
                                ),
                              ),
                            );
                          }
                          return ProductReviewCard(
                            review: _reviews[index],
                            onOpenMedia: _openMedia,
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
