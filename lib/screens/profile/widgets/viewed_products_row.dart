import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';

/// Блок «Недавно смотрели» (горизонтальная карусель ProductCard).
class ViewedProductsRow extends StatelessWidget {
  /// Создаёт блок.
  const ViewedProductsRow({
    required this.products,
    required this.pageController,
    required this.onAllTap,
    required this.onPanDown,
    super.key,
  });

  /// Просмотренные товары.
  final List<Product> products;

  /// Контроллер PageView (nullable — создаётся после initState).
  final PageController? pageController;

  /// Колбэк «Все ›» (переход к списку).
  final VoidCallback onAllTap;

  /// Колбэк касания карусели (пауза автопрокрутки).
  final VoidCallback onPanDown;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();

    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth - 1) / 2;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: GestureDetector(
              onTap: onAllTap,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Недавно смотрели',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  Text(
                    'Все ›',
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: cardWidth * 1.35 + 100,
            child: GestureDetector(
              onPanDown: (_) => onPanDown(),
              child: PageView.builder(
                controller: pageController,
                physics: const ClampingScrollPhysics(),
                padEnds: false,
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final isFirst = index == 0;
                  final isLast = index == products.length - 1;
                  return Padding(
                    padding: EdgeInsets.only(
                      left: isFirst ? 0 : 0.5,
                      right: isLast ? 0 : 0.5,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ProductCard(product: products[index]),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
