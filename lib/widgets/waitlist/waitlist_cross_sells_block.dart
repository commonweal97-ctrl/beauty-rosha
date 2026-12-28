import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:beauty_rosha/widgets/product/cross_sells_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Блок «Похожие товары» (кросс-сейлы) в элементе листа ожидания.
class WaitlistCrossSellsBlock extends StatelessWidget {
  /// Создаёт блок кросс-сейлов.
  const WaitlistCrossSellsBlock({required this.crossSells, super.key});

  /// Кросс-сейлы.
  final List<ProductCrossSell> crossSells;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final itemWidth = (screenWidth - 24 - 12 - 5 * 6) / 6;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              useRootNavigator: true,
              builder: (ctx) => CrossSellsSheet(
                crossSells: crossSells,
                onTap: (slug) => MainShell.push<void>(
                  context,
                  ProductDetailScreen(slug: slug),
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Похожие товары',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textMuted,
                  ),
                ),
                Text(
                  'Все ›',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: itemWidth * 4 / 3,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: crossSells.length.clamp(0, 6),
            itemBuilder: (context, index) {
              final item = crossSells[index];
              return Padding(
                padding: EdgeInsets.only(right: index < 5 ? 6 : 0),
                child: GestureDetector(
                  onTap: () => MainShell.push<void>(
                    context,
                    ProductDetailScreen(slug: item.slug),
                  ),
                  child: ImageLoader(
                    imageUrl: item.mainImage,
                    width: itemWidth,
                    height: itemWidth * 4 / 3,
                    borderRadius: 8,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
