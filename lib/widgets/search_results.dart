// lib/widgets/search_results.dart
//
// SearchResults — сетка товаров (результаты поиска).
//
// Используется в CatalogScreen (при _isSearching).
// Данные — SearchProvider (products, total, hasMore, isLoading).
// Пагинация — ScrollController + SearchProvider.loadMore().

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../providers/search_provider.dart';
import 'product_card.dart';
import '../core/adaptive_grid.dart';

class SearchResults extends StatefulWidget {
  final ScrollController? scrollController;
  final VoidCallback onPriceTap;
  final VoidCallback onBrandTap;
  final VoidCallback onStockTap;
  final VoidCallback onColorTap;
  final VoidCallback onResetTap;
  final bool hasPrice;
  final bool hasBrand;
  final bool hasStock;
  final bool hasColor;
  final bool hasAnyFilter;

  const SearchResults({
    super.key,
    this.scrollController,
    required this.onPriceTap,
    required this.onBrandTap,
    required this.onStockTap,
    required this.onColorTap,
    required this.onResetTap,
    this.hasPrice = false,
    this.hasBrand = false,
    this.hasStock = false,
    this.hasColor = false,
    this.hasAnyFilter = false,
  });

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
          gridDelegate: const AdaptiveProductGridDelegate(
            crossAxisCount: 2,
            crossAxisSpacing: 1,
            mainAxisSpacing: 1,
            contentHeight: 90,
          ),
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
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}
