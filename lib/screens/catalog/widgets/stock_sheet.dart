// lib/screens/catalog/widgets/stock_sheet.dart
//
// Нижний лист фильтра по наличию (catalog/search).
// Без провайдеров: currentStock и onSelect передаются снаружи.

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Нижний лист фильтра по наличию.
class StockSheet {
  /// Показывает лист фильтра по наличию.
  ///
  /// [currentStock] — текущее значение ('all' | 'in_stock' | 'out_of_stock').
  /// [onSelect] — колбэк выбора значения.
  static Future<void> show(
    BuildContext context, {
    required String currentStock,
    required void Function(String value) onSelect,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Наличие',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            _StockOption(
              label: 'Все товары',
              value: 'all',
              current: currentStock,
              onTap: () {
                Navigator.pop(ctx);
                onSelect('all');
              },
            ),
            _StockOption(
              label: 'В наличии',
              value: 'in_stock',
              current: currentStock,
              onTap: () {
                Navigator.pop(ctx);
                onSelect('in_stock');
              },
            ),
            _StockOption(
              label: 'Нет в наличии',
              value: 'out_of_stock',
              current: currentStock,
              onTap: () {
                Navigator.pop(ctx);
                onSelect('out_of_stock');
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _StockOption extends StatelessWidget {
  const _StockOption({
    required this.label,
    required this.value,
    required this.current,
    required this.onTap,
  });

  final String label;
  final String value;
  final String current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isSelected = current == value;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? context.colors.brandLight : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected
                      ? context.colors.brand
                      : context.colors.textPrimary,
                ),
              ),
            ),
            if (isSelected)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: context.colors.brand,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 14),
              ),
          ],
        ),
      ),
    );
  }
}
