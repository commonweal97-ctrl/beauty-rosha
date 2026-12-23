// lib/widgets/search_results.dart
//
// SearchResults — сетка товаров (результаты поиска).
//
// Используется в CatalogScreen (при _isSearching).
// Данные — SearchProvider (products, total, hasMore, isLoading).
// Пагинация — ScrollController + SearchProvider.loadMore().

import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/screens/catalog/also_products_pager.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Результаты поиска (фильтры + список).
class SearchResults extends StatefulWidget {
  /// Создаёт результаты.
  const SearchResults({
    required this.onPriceTap,
    required this.onBrandTap,
    required this.onStockTap,
    required this.onColorTap,
    required this.onResetTap,
    super.key,
    this.scrollController,
    this.hasPrice = false,
    this.hasBrand = false,
    this.hasStock = false,
    this.hasColor = false,
    this.hasAnyFilter = false,
    this.alsoPager,
    this.onAlsoLoadMore,
  });

  /// Скролл-контроллер.
  final ScrollController? scrollController;

  /// Тап по цене.
  final VoidCallback onPriceTap;

  /// Тап по бренду.
  final VoidCallback onBrandTap;

  /// Тап по наличию.
  final VoidCallback onStockTap;

  /// Тап по цвету.
  final VoidCallback onColorTap;

  /// Сброс фильтров.
  final VoidCallback onResetTap;

  /// Фильтр цены активен.
  final bool hasPrice;

  /// Фильтр бренда активен.
  final bool hasBrand;

  /// Фильтр наличия активен.
  final bool hasStock;

  /// Фильтр цвета активен.
  final bool hasColor;

  /// Любой фильтр.
  final bool hasAnyFilter;

  /// Пагинатор блока «Смотрите также» (рекомендации).
  final AlsoProductsPager? alsoPager;

  /// Загрузчик следующей страницы «Смотрите также».
  final VoidCallback? onAlsoLoadMore;

  @override
  State<SearchResults> createState() => _SearchResultsState();
}

class _SearchResultsState extends State<SearchResults> {
  late ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.scrollController ?? ScrollController();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    if (widget.scrollController == null) {
      _controller.dispose();
    } else {
      _controller.removeListener(_onScroll);
    }
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final pos = _controller.position.pixels;
    final max = _controller.position.maxScrollExtent;
    if (pos >= max - 1000) {
      final search = context.read<SearchProvider>();
      if (search.hasMore && !search.isLoading) {
        search.loadMore();
      } else if (widget.alsoPager != null &&
          widget.alsoPager!.hasMore &&
          !widget.alsoPager!.loading &&
          widget.onAlsoLoadMore != null) {
        widget.onAlsoLoadMore!();
      }
    }
  }

  Widget _buildChip(
    BuildContext context,
    String label,
    bool active,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: active
                    ? context.colors.brand
                    : context.colors.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down,
              size: 18,
              color: active ? context.colors.brand : context.colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResetChip(BuildContext context, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: context.colors.brandLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: context.colors.brand.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          'Сбросить',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: context.colors.brand,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProvider>();

    if (search.isLoading && search.products.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: context.colors.brand),
      );
    }

    if (search.products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: context.colors.textMuted),
            const SizedBox(height: 16),
            Text(
              'Ничего не найдено',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Попробуйте изменить запрос',
              style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            ),
          ],
        ),
      );
    }

    return CustomScrollView(
      controller: _controller,
      slivers: [
        // Ozon-fix: чипы фильтров (на белом фоне, под AppBar).
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildChip(
                    context,
                    'Цена',
                    widget.hasPrice,
                    widget.onPriceTap,
                  ),
                  const SizedBox(width: 8),
                  _buildChip(
                    context,
                    'Бренд',
                    widget.hasBrand,
                    widget.onBrandTap,
                  ),
                  const SizedBox(width: 8),
                  _buildChip(
                    context,
                    'Цвет',
                    widget.hasColor,
                    widget.onColorTap,
                  ),
                  const SizedBox(width: 8),
                  _buildChip(
                    context,
                    'Наличие',
                    widget.hasStock,
                    widget.onStockTap,
                  ),
                  if (widget.hasAnyFilter) ...[
                    const SizedBox(width: 8),
                    _buildResetChip(context, widget.onResetTap),
                  ],
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Text(
              '${search.total} товаров',
              style: TextStyle(fontSize: 13, color: context.colors.textMuted),
            ),
          ),
        ),
        SliverGrid(
          gridDelegate: const AdaptiveProductGridDelegate(),
          delegate: SliverChildBuilderDelegate((ctx, index) {
            if (index >= search.products.length) {
              return const ProductCardSkeleton();
            }
            return ProductCard(
              product: search.products[index],
              searchQuery: search.query,
              searchPosition: index + 1,
            );
          }, childCount: search.products.length + (search.hasMore ? 4 : 0)),
        ),
        if (widget.alsoPager != null && widget.alsoPager!.products.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: Text(
                'Смотрите также',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),
        if (widget.alsoPager != null && widget.alsoPager!.products.isNotEmpty)
          SliverGrid(
            gridDelegate: const AdaptiveProductGridDelegate(),
            delegate: SliverChildBuilderDelegate(
              (ctx, index) {
                final pager = widget.alsoPager!;
                if (index >= pager.products.length) {
                  if (!pager.hasMore && !pager.loading) return null;
                  return const ProductCardSkeleton();
                }
                return ProductCard(product: pager.products[index]);
              },
              childCount:
                  widget.alsoPager!.products.length +
                  ((widget.alsoPager!.hasMore || widget.alsoPager!.loading)
                      ? 4
                      : 0),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}
