import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';

/// Сетка товаров на экране «Спасибо за заказ» (upsells/recommendations).
class ThankYouProductGrid extends StatelessWidget {
  /// Создаёт сетку.
  const ThankYouProductGrid({required this.products, super.key});

  /// Товары.
  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: const AdaptiveProductGridDelegate(),
        itemCount: products.length,
        itemBuilder: (context, index) => ProductCard(product: products[index]),
      ),
    );
  }
}
