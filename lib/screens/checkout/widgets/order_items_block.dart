// lib/screens/checkout/widgets/order_items_block.dart
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Список товаров в заказе (checkout).
class OrderItemsBlock extends StatelessWidget {
  /// Создаёт блок.
  const OrderItemsBlock({super.key, this.selectedIds});

  /// Снапшот выбора checkout; null — fallback на live cart.checkedIds.
  final List<int>? selectedIds;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final selected = selectedIds?.toSet() ?? cart.checkedIds;

    // ✅ Только выбранные товары (снапшот checkout)
    final items = cart.details.entries
        .where((e) => selected.contains(e.key))
        .map((e) => e.value)
        .toList();

    if (items.isEmpty) return const SizedBox();

    return Container(
      color: context.colors.surface,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ваш заказ',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: 130,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final item = items[i];
                final slug = item['slug'] as String? ?? '';
                final image =
                    item['main_image_card'] as String? ??
                    item['main_image'] as String? ??
                    '';
                final qty = item['quantity'] as int;
                final cdnUrl = CdnService.imageUrl(image);
                final fallbackUrl = CdnService.imageUrlFallback(image);

                return GestureDetector(
                  onTap: slug.isEmpty
                      ? null
                      : () => MainShell.push<void>(
                          context,
                          ProductDetailScreen(slug: slug),
                        ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 80,
                          height: 106,
                          color: context.colors.surfaceAlt,
                          child: image.isNotEmpty
                              ? AppCachedImage(
                                  imageUrl: cdnUrl,
                                  fit: BoxFit.cover,
                                  fadeInDuration: Duration.zero,
                                  placeholder: (_, _) => ColoredBox(
                                    color: context.colors.surfaceAlt,
                                    child: Center(
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 1.5,
                                          color: context.colors.brand,
                                        ),
                                      ),
                                    ),
                                  ),
                                  errorWidget: (_, _, _) => AppCachedImage(
                                    imageUrl: fallbackUrl,
                                    fit: BoxFit.cover,
                                    fadeInDuration: Duration.zero,
                                    placeholder: (_, _) => ColoredBox(
                                      color: context.colors.surfaceAlt,
                                      child: Center(
                                        child: SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 1.5,
                                            color: context.colors.brand,
                                          ),
                                        ),
                                      ),
                                    ),
                                    errorWidget: (_, _, _) => ColoredBox(
                                      color: context.colors.surfaceAlt,
                                      child: Icon(
                                        Icons.image,
                                        color: context.colors.textDisabled,
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.image,
                                  color: context.colors.textDisabled,
                                ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.surfaceAlt,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '×$qty',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.colors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
