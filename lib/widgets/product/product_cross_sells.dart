// lib/widgets/product/product_cross_sells.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/widgets/product/cross_sells_sheet.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Блок кросс-сейлов на карточке.
class ProductCrossSells extends StatelessWidget {
  /// Создаёт блок.
  const ProductCrossSells({
    required this.crossSells,
    required this.onTap,
    super.key,
    this.currentSlug,
  });

  /// Кросс-сейлы.
  final List<ProductCrossSell> crossSells;

  /// Тап по товару.
  final void Function(String slug) onTap;

  /// Текущий slug (исключить).
  final String? currentSlug;

  String _imageUrl(String url) {
    if (url.startsWith('http')) return url;
    return '${ApiConfig.baseUrl}/$url';
  }

  @override
  Widget build(BuildContext context) {
    final itemWidth = (MediaQuery.of(context).size.width - 32 - 35) / 6;
    final showScroll = crossSells.length > 6;

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Изображения
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 12),
            child: showScroll
                ? SizedBox(
                    height: itemWidth * 4 / 3,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: crossSells.length,
                      itemBuilder: (context, index) {
                        final item = crossSells[index];
                        final isCurrent = item.slug == currentSlug;
                        return Padding(
                          padding: EdgeInsets.only(
                            right: index < crossSells.length - 1 ? 6 : 0,
                          ),
                          child: GestureDetector(
                            onTap: () => onTap(item.slug),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: isCurrent
                                    ? Border.all(
                                        color: context.colors.brand,
                                        width: 2,
                                      )
                                    : null,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  isCurrent ? 6 : 8,
                                ),
                                child: SizedBox(
                                  width: itemWidth,
                                  child: AspectRatio(
                                    aspectRatio: 3 / 4,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        CachedNetworkImage(
                                          imageUrl: _imageUrl(
                                            (item.mainImage ?? '')
                                                .replaceAll(
                                                  'main.webp',
                                                  'main_card.webp',
                                                )
                                                .replaceAll(
                                                  'main_detail.webp',
                                                  'main_card.webp',
                                                ),
                                          ),
                                          fit: BoxFit.cover,
                                          placeholder: (_, _) => Container(
                                            color: context.colors.surfaceAlt,
                                          ),
                                          errorWidget: (_, _, _) => ColoredBox(
                                            color: context.colors.surfaceAlt,
                                            child: Icon(
                                              Icons.image,
                                              color:
                                                  context.colors.textDisabled,
                                            ),
                                          ),
                                        ),
                                        if (isCurrent)
                                          Container(
                                            color: Colors.black.withValues(
                                              alpha: 0.25,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: crossSells.take(6).toList().asMap().entries.map(
                        (entry) {
                          final index = entry.key;
                          final item = entry.value;
                          final isLast = index == crossSells.length - 1;
                          final isCurrent = item.slug == currentSlug;

                          return Padding(
                            padding: EdgeInsets.only(right: isLast ? 0 : 5),
                            child: GestureDetector(
                              onTap: () => onTap(item.slug),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: isCurrent
                                      ? Border.all(
                                          color: context.colors.brand,
                                          width: 2,
                                        )
                                      : null,
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    isCurrent ? 6 : 8,
                                  ),
                                  child: SizedBox(
                                    width: itemWidth,
                                    child: AspectRatio(
                                      aspectRatio: 3 / 4,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          CachedNetworkImage(
                                            imageUrl: _imageUrl(
                                              (item.mainImage ?? '')
                                                  .replaceAll(
                                                    'main.webp',
                                                    'main_card.webp',
                                                  )
                                                  .replaceAll(
                                                    'main_detail.webp',
                                                    'main_card.webp',
                                                  ),
                                            ),
                                            fit: BoxFit.cover,
                                            placeholder: (_, _) => Container(
                                              color: context.colors.surfaceAlt,
                                            ),
                                            errorWidget: (_, _, _) =>
                                                ColoredBox(
                                                  color:
                                                      context.colors.surfaceAlt,
                                                  child: Icon(
                                                    Icons.image,
                                                    color: context
                                                        .colors
                                                        .textDisabled,
                                                  ),
                                                ),
                                          ),
                                          if (isCurrent)
                                            Container(
                                              color: Colors.black.withValues(
                                                alpha: 0.25,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ).toList(),
                    ),
                  ),
          ),

          // Подпись: слева количество, справа "Все X"
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${crossSells.length} похожих товаров',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textMuted,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      useRootNavigator: true,
                      builder: (ctx) =>
                          CrossSellsSheet(crossSells: crossSells, onTap: onTap),
                    );
                  },
                  child: Text(
                    'Все ${crossSells.length} ›',
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
