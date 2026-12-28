// lib/widgets/product/also_products_grid.dart
import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';

/// Сетка «Смотрите также» (Sliver).
class AlsoProductsGrid extends StatelessWidget {
  /// Создаёт сетку «Смотрите также».
  const AlsoProductsGrid({
    required this.products,
    required this.loading,
    required this.onNeedLoad,
    super.key,
  });

  /// Загруженные товары.
  final List<Product> products;

  /// Идёт ли догрузка.
  final bool loading;

  /// Колбэк запроса загрузки (вызывается, если пусто и не грузится).
  final VoidCallback onNeedLoad;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty && !loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onNeedLoad());
    }

    if (loading && products.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(color: context.colors.brand),
        ),
      );
    }

    if (products.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Text(
              'Нет товаров',
              style: TextStyle(color: context.colors.textMuted),
            ),
          ),
        ),
      );
    }

    return SliverGrid(
      gridDelegate: const AdaptiveProductGridDelegate(),
      delegate: SliverChildBuilderDelegate((context, index) {
        if (index >= products.length) {
          return const ProductCardSkeleton();
        }
        return ProductCard(product: products[index]);
      }, childCount: products.length + (loading ? 4 : 0)),
    );
  }
}
