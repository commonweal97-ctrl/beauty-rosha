import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';

/// Сетка рекомендаций «Недавно смотрели» (загрузка/пусто/товары).
class RecentlyViewed extends StatelessWidget {
  /// Создаёт сетку.
  const RecentlyViewed({
    required this.products,
    required this.isLoading,
    required this.hasMore,
    super.key,
  });

  /// Товары.
  final List<Product> products;

  /// Идёт загрузка.
  final bool isLoading;

  /// Есть ли ещё (показать скелетоны).
  final bool hasMore;

  @override
  Widget build(BuildContext context) {
    if (isLoading && products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const AdaptiveProductGridDelegate(),
          itemCount: 6,
          itemBuilder: (_, _) => const ProductCardSkeleton(),
        ),
      );
    }
    if (products.isEmpty && !isLoading) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Text(
            'Нет рекомендаций',
            style: TextStyle(color: context.colors.textMuted),
          ),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const AdaptiveProductGridDelegate(),
      itemCount: products.length + (hasMore ? 4 : 0),
      itemBuilder: (context, index) {
        if (index >= products.length) return const ProductCardSkeleton();
        return ProductCard(product: products[index]);
      },
    );
  }
}
