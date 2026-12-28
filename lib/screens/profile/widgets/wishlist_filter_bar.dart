import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Панель фильтров избранного (сортировка и наличие).
class WishlistFilterBar extends StatelessWidget {
  /// Создаёт панель фильтров.
  const WishlistFilterBar({
    required this.sortLabel,
    required this.inStock,
    required this.onSortTap,
    required this.onInStockToggle,
    super.key,
  });

  /// Текущая подпись сортировки.
  final String sortLabel;

  /// Выбран ли фильтр «Снова в наличии».
  final bool inStock;

  /// Открывает выбор сортировки.
  final VoidCallback onSortTap;

  /// Переключает фильтр наличия.
  final VoidCallback onInStockToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip(context, sortLabel, true, onSortTap),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: onInStockToggle,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: inStock
                        ? context.colors.brand
                        : context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: inStock
                          ? context.colors.brand
                          : context.colors.border,
                    ),
                  ),
                  child: inStock
                      ? Icon(
                          Icons.check,
                          size: 14,
                          color: context.colors.onBrand,
                        )
                      : null,
                ),
                const SizedBox(width: 8),
                Text(
                  'Снова в наличии',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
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
