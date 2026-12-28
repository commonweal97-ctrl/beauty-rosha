// lib/screens/profile/widgets/purchases_content.dart
import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/services/purchase_service.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';

/// Содержимое экрана покупок: поиск, статистика, фильтры и товары.
class PurchasesContent extends StatelessWidget {
  /// Создаёт содержимое.
  const PurchasesContent({
    required this.topPadding,
    required this.bottomPadding,
    required this.scrollController,
    required this.searchController,
    required this.stats,
    required this.isLoading,
    required this.items,
    required this.sortLabel,
    required this.stockLabel,
    required this.brand,
    required this.onSubmittedSearch,
    required this.onSearchEmpty,
    required this.onClearSearch,
    required this.onOpenRated,
    required this.onOpenUnrated,
    required this.onShowSortSheet,
    required this.onShowStockSheet,
    required this.onShowBrandSheet,
    required this.onOpenProduct,
    super.key,
  });

  /// Верхний отступ.
  final double topPadding;

  /// Нижний отступ.
  final double bottomPadding;

  /// Контроллер скролла.
  final ScrollController scrollController;

  /// Контроллер поиска.
  final TextEditingController searchController;

  /// Статистика покупок.
  final PurchaseStats? stats;

  /// Идёт загрузка.
  final bool isLoading;

  /// Список покупок.
  final List<PurchasedProduct> items;

  /// Подпись текущей сортировки.
  final String sortLabel;

  /// Подпись текущего наличия.
  final String stockLabel;

  /// Выбранный бренд.
  final String? brand;

  /// Поиск отправлен.
  final VoidCallback onSubmittedSearch;

  /// Поле поиска стало пустым.
  final VoidCallback onSearchEmpty;

  /// Нажата кнопка очистки поиска.
  final VoidCallback onClearSearch;

  /// Открыть оценённые.
  final VoidCallback onOpenRated;

  /// Открыть ожидающие оценки.
  final VoidCallback onOpenUnrated;

  /// Открыть выбор сортировки.
  final VoidCallback onShowSortSheet;

  /// Открыть выбор наличия.
  final VoidCallback onShowStockSheet;

  /// Открыть выбор бренда.
  final VoidCallback onShowBrandSheet;

  /// Открыть товар по slug.
  final ValueChanged<String> onOpenProduct;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(height: topPadding + 48),
        Expanded(
          child: CustomScrollView(
            controller: scrollController,
            slivers: [
              // 🔥 Отступ от хедера
              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // 🔥 Блок поиска
              SliverToBoxAdapter(
                child: Container(
                  color: context.colors.surface,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: context.colors.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.colors.surfaceAlt),
                    ),
                    child: TextField(
                      controller: searchController,
                      onSubmitted: (_) => onSubmittedSearch(),
                      onChanged: (value) {
                        if (value.isEmpty) onSearchEmpty();
                      },
                      style: const TextStyle(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Название, артикул, бренд, цвет',
                        hintStyle: TextStyle(
                          color: context.colors.textDisabled,
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: context.colors.textMuted,
                          size: 22,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        suffixIcon: searchController.text.isNotEmpty
                            ? GestureDetector(
                                onTap: onClearSearch,
                                child: Icon(
                                  Icons.close,
                                  size: 18,
                                  color: context.colors.textMuted,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
              ),

              // 🔥 Серый разделитель
              const SliverToBoxAdapter(child: SizedBox(height: 10)),

              // 🔥 Блок статистики — только "Оценено" и "Ждут оценки"
              if (stats != null)
                SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildStatItem(
                          context,
                          CustomPaint(
                            size: const Size(28, 26),
                            painter: _StarPainter(color: context.colors.brand),
                          ),
                          '${stats!.ratedCount}',
                          'Оценено',
                          onOpenRated,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildStatItem(
                          context,
                          CustomPaint(
                            size: const Size(28, 26),
                            painter: _StarBorderPainter(
                              color: context.colors.brand,
                            ),
                          ),
                          '${stats!.unratedCount}',
                          'Ждут оценки',
                          onOpenUnrated,
                        ),
                      ),
                    ],
                  ),
                ),

              // 🔥 Серый разделитель
              if (stats != null)
                const SliverToBoxAdapter(child: SizedBox(height: 10)),

              // 🔥 Блок фильтров
              SliverToBoxAdapter(
                child: Container(
                  color: context.colors.surface,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(
                          context,
                          sortLabel,
                          true,
                          onShowSortSheet,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context,
                          stockLabel,
                          true,
                          onShowStockSheet,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context,
                          brand ?? 'Бренд',
                          brand != null,
                          onShowBrandSheet,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 🔥 Товары
              if (isLoading && items.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(
                      color: context.colors.brand,
                    ),
                  ),
                )
              else if (items.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shopping_bag_outlined,
                          size: 64,
                          color: context.colors.textDisabled,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Нет купленных товаров',
                          style: TextStyle(
                            fontSize: 16,
                            color: context.colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.only(bottom: 100 + bottomPadding),
                  sliver: SliverGrid(
                    gridDelegate: const AdaptiveProductGridDelegate(),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      if (index >= items.length) {
                        return const ProductCardSkeleton();
                      }
                      final item = items[index];
                      return GestureDetector(
                        onTap: () => onOpenProduct(item.product.slug),
                        child: ProductCard(product: item.product),
                      );
                    }, childCount: items.length + (isLoading ? 4 : 0)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    Widget customIcon,
    String count,
    String label,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            customIcon,
            const SizedBox(height: 8),
            Text(
              count,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: context.colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context,
    String label,
    bool isActive,
    VoidCallback onTap,
  ) {
    return GestureDetector(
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
}

// 🔥 Кастомные иконки как в профиле
class _StarPainter extends CustomPainter {
  _StarPainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..scale(size.width / 24)
      ..drawPath(
        Path()
          ..moveTo(12, 2)
          ..lineTo(15.09, 8.26)
          ..lineTo(22, 9.27)
          ..lineTo(17, 14.14)
          ..lineTo(18.18, 21.02)
          ..lineTo(12, 17.77)
          ..lineTo(5.82, 21.02)
          ..lineTo(7, 14.14)
          ..lineTo(2, 9.27)
          ..lineTo(8.91, 8.26)
          ..close(),
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StarBorderPainter extends CustomPainter {
  _StarBorderPainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..scale(size.width / 24)
      ..drawPath(
        Path()
          ..moveTo(12, 2)
          ..lineTo(15.09, 8.26)
          ..lineTo(22, 9.27)
          ..lineTo(17, 14.14)
          ..lineTo(18.18, 21.02)
          ..lineTo(12, 17.77)
          ..lineTo(5.82, 21.02)
          ..lineTo(7, 14.14)
          ..lineTo(2, 9.27)
          ..lineTo(8.91, 8.26)
          ..close(),
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
