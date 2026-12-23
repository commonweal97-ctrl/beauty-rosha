// lib/screens/catalog/widgets/sort_sheet.dart
//
// Нижний лист сортировки (catalog/search).
// Без провайдеров: currentSort и onSelect передаются снаружи.

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Нижний лист сортировки.
class SortSheet {
  /// Показывает лист сортировки.
  ///
  /// [currentSort] — текущий ключ сортировки ('popular' | 'price_asc' | ...).
  /// [onSelect] — колбэк выбора ключа.
  static Future<void> show(
    BuildContext context, {
    required String currentSort,
    required void Function(String key) onSelect,
  }) {
    const sorts = [
      {'key': 'popular', 'label': 'Популярные'},
      {'key': 'price_asc', 'label': 'Дешевле'},
      {'key': 'price_desc', 'label': 'Дороже'},
      {'key': 'newest', 'label': 'Новинки'},
    ];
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
              'Какие товары показывать сначала',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            ...sorts.map(
              (s) => _SortOption(
                label: s['label']!,
                isSelected: currentSort == s['key'],
                onTap: () {
                  Navigator.pop(ctx);
                  onSelect(s['key']!);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortOption extends StatelessWidget {
  const _SortOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
