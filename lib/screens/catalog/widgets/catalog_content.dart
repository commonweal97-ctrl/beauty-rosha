// lib/screens/catalog/widgets/catalog_content.dart
import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/plural.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/screens/catalog/also_products_pager.dart';
import 'package:beauty_rosha/screens/catalog/widgets/catalog_brand_header.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Основное содержимое каталога (без режима поиска).
class CatalogContent extends StatelessWidget {
  /// Создаёт содержимое каталога.
  const CatalogContent({
    required this.catalog,
    required this.alsoPager,
    required this.scrollController,
    required this.hasBrand,
    required this.brandId,
    required this.brandLogo,
    required this.bottomPadding,
    required this.onRefresh,
    required this.onShowPriceSheet,
    required this.onShowBrandSheet,
    required this.onShowColorSheet,
    required this.onShowCategorySheet,
    required this.onShowStockSheet,
    super.key,
  });

  /// Каталог.
  final CatalogProvider catalog;

  /// Пагинация блока «Смотрите также».
  final AlsoProductsPager alsoPager;

  /// Контроллер скролла.
  final ScrollController scrollController;

  /// Показывать ли шапку бренда.
  final bool hasBrand;

  /// ID бренда.
  final int? brandId;

  /// Логотип бренда.
  final String? brandLogo;

  /// Нижний отступ.
  final double bottomPadding;

  /// Обновление списка свайпом.
  final RefreshCallback onRefresh;

  /// Открыть выбор цены.
  final VoidCallback onShowPriceSheet;

  /// Открыть выбор бренда.
  final VoidCallback onShowBrandSheet;

  /// Открыть выбор цвета.
  final VoidCallback onShowColorSheet;

  /// Открыть выбор категории.
  final VoidCallback onShowCategorySheet;

  /// Открыть выбор наличия.
  final VoidCallback onShowStockSheet;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: context.colors.brand,
                onRefresh: onRefresh,
                child: CustomScrollView(
                  controller: scrollController,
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
                      const SliverToBoxAdapter(child: SizedBox(height: 12)),
                      if (hasBrand) ...[
                        SliverToBoxAdapter(
                          child: Consumer<FavoriteBrandsProvider>(
                            builder: (context, favProvider, _) {
                              final id = brandId;
                              final isFav =
                                  id != null && favProvider.isFavorite(id);
                              return CatalogBrandHeader(
                                brandName: catalog.brand!,
                                total: catalog.total,
                                brandId: brandId,
                                isFavorite: isFav,
                                isLoadingFav:
                                    id != null && favProvider.isLoading(id),
                                brandLogo: brandLogo,
                                onToggleFav: id == null
                                    ? () {}
                                    : () => favProvider.toggle(id),
                                pluralItems: itemsWord,
                              );
                            },
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 8)),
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
                                  context,
                                  'Цена',
                                  catalog.priceFrom != null ||
                                      catalog.priceTo != null,
                                  onShowPriceSheet,
                                ),
                                const SizedBox(width: 8),
                                if (!hasBrand) ...[
                                  _buildFilterChip(
                                    context,
                                    'Бренд',
                                    catalog.brand != null,
                                    onShowBrandSheet,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                _buildFilterChip(
                                  context,
                                  'Цвет',
                                  catalog.color != null,
                                  onShowColorSheet,
                                ),
                                const SizedBox(width: 8),
                                _buildFilterChip(
                                  context,
                                  'Категория',
                                  catalog.categoryId != null,
                                  onShowCategorySheet,
                                ),
                                const SizedBox(width: 8),
                                _buildFilterChip(
                                  context,
                                  'Наличие',
                                  catalog.stock != 'all',
                                  onShowStockSheet,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (catalog.products.isEmpty && !catalog.isLoading)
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
                                    color: context.colors.textDisabled,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else ...[
                        SliverGrid(
                          gridDelegate: const AdaptiveProductGridDelegate(),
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
                            gridDelegate: const AdaptiveProductGridDelegate(),
                            delegate: SliverChildBuilderDelegate(
                              (ctx, index) {
                                if (index >= alsoPager.products.length) {
                                  if (!alsoPager.hasMore &&
                                      !alsoPager.loading) {
                                    return null;
                                  }
                                  return const ProductCardSkeleton();
                                }
                                return ProductCard(
                                  product: alsoPager.products[index],
                                );
                              },
                              childCount:
                                  alsoPager.products.length +
                                  (alsoPager.hasMore || alsoPager.loading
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
          child: ScrollToTopButton(scrollController: scrollController),
        ),
      ],
    );
  }

  Widget _buildFilterChip(
    BuildContext context,
    String label,
    bool isActive,
    VoidCallback onTap,
  ) => GestureDetector(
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
