// lib/widgets/product/upsells_grid.dart
import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';

/// Сетка «Покупают вместе» (Sliver).
class UpsellsGrid extends StatelessWidget {
  /// Создаёт сетку «Покупают вместе».
  const UpsellsGrid({required this.upsells, super.key});

  /// Кросс-селлы (upsells) товара.
  final List<ProductCrossSell> upsells;

  @override
  Widget build(BuildContext context) {
    if (upsells.isEmpty) {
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
        final u = upsells[index];
        return ProductCard(
          product: Product(
            id: u.id,
            name: u.name,
            slug: u.slug,
            price: u.price,
            salePrice: u.salePrice,
            cardPrice: u.cardPrice,
            stock: u.stock,
            mainImage: u.mainImage,
            gallery: u.gallery,
          ),
        );
      }, childCount: upsells.length),
    );
  }
}
