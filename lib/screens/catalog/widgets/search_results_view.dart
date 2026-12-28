// lib/screens/catalog/widgets/search_results_view.dart
import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/screens/catalog/widgets/search_chips.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';

/// Результаты поиска.
class SearchResultsView extends StatelessWidget {
  /// Создаёт результаты поиска.
  const SearchResultsView({
    required this.products,
    required this.alsoProducts,
    required this.isLoading,
    required this.hasMore,
    required this.alsoLoading,
    required this.query,
    required this.total,
    required this.popular,
    required this.history,
    required this.priceFrom,
    required this.priceTo,
    required this.brand,
    required this.stock,
    required this.scrollController,
    required this.onQueryTap,
    required this.onPriceTap,
    required this.onBrandTap,
    required this.onStockTap,
    required this.onAlsoLoadMore,
    super.key,
  });

  /// Найденные товары.
  final List<Product> products;

  /// Товары «Смотрите также».
  final List<Product> alsoProducts;

  /// Идёт загрузка результатов.
  final bool isLoading;

  /// Есть следующая страница.
  final bool hasMore;

  /// Идёт загрузка «Смотрите также».
  final bool alsoLoading;

  /// Текущий запрос.
  final String query;

  /// Всего найдено.
  final int total;

  /// Популярные запросы.
  final List<dynamic> popular;

  /// История запросов.
  final List<String> history;

  /// Фильтр цены от.
  final double? priceFrom;

  /// Фильтр цены до.
  final double? priceTo;

  /// Фильтр бренда.
  final String? brand;

  /// Фильтр наличия.
  final String stock;

  /// Контроллер скролла.
  final ScrollController scrollController;

  /// Выбрать запрос.
  final ValueChanged<String> onQueryTap;

  /// Открыть выбор цены.
  final VoidCallback onPriceTap;

  /// Открыть выбор бренда.
  final VoidCallback onBrandTap;

  /// Открыть выбор наличия.
  final VoidCallback onStockTap;

  /// Загрузить «Смотрите также».
  final VoidCallback onAlsoLoadMore;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: scrollController,
      slivers: [
        if (popular.isNotEmpty || history.isNotEmpty)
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
                        ...history
                            .take(5)
                            .map(
                              (q) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: SearchQueryChip(
                                  label: q,
                                  isPopular: false,
                                  onTap: () => onQueryTap(q),
                                ),
                              ),
                            ),
                        ...popular.take(8).map((p) {
                          final label = p is String
                              ? p
                              : asString(asMap(p)?['query']) ?? '';
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: SearchQueryChip(
                              label: label,
                              isPopular: true,
                              onTap: () => onQueryTap(label),
                            ),
                          );
                        }),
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
                      SearchFilterChip(
                        label: 'Цена',
                        isActive: priceFrom != null || priceTo != null,
                        onTap: onPriceTap,
                      ),
                      const SizedBox(width: 8),
                      SearchFilterChip(
                        label: 'Бренд',
                        isActive: brand != null,
                        onTap: onBrandTap,
                      ),
                      const SizedBox(width: 8),
                      SearchFilterChip(
                        label: 'Наличие',
                        isActive: stock != 'all',
                        onTap: onStockTap,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$total товаров',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isLoading && products.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: CircularProgressIndicator(color: context.colors.brand),
            ),
          )
        else if (products.isEmpty)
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
              if (index >= products.length) {
                return const ProductCardSkeleton();
              }
              return ProductCard(
                product: products[index],
                searchQuery: query,
                searchPosition: index + 1,
              );
            }, childCount: products.length + (hasMore ? 4 : 0)),
          ),
          if (!hasMore && products.isNotEmpty)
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
          if (!hasMore)
            SliverGrid(
              gridDelegate: const AdaptiveProductGridDelegate(),
              delegate: SliverChildBuilderDelegate((ctx, index) {
                if (index >= alsoProducts.length) {
                  onAlsoLoadMore();
                  return const ProductCardSkeleton();
                }
                return ProductCard(product: alsoProducts[index]);
              }, childCount: alsoProducts.length + (alsoLoading ? 4 : 0)),
            ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}
