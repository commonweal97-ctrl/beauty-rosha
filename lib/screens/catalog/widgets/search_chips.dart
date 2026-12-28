// lib/screens/catalog/widgets/search_chips.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:material_ui/material_ui.dart';

/// Чип популярного или недавнего запроса.
class SearchQueryChip extends StatelessWidget {
  /// Создаёт чип запроса.
  const SearchQueryChip({
    required this.label,
    required this.isPopular,
    required this.onTap,
    super.key,
  });

  /// Текст запроса.
  final String label;

  /// Популярный запрос.
  final bool isPopular;

  /// Обработчик нажатия.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticService.selection();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isPopular
              ? context.colors.warning.withValues(alpha: 0.15)
              : context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isPopular ? context.colors.warning : context.colors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: isPopular
                ? context.colors.warning
                : context.colors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Чип фильтра поиска.
class SearchFilterChip extends StatelessWidget {
  /// Создаёт чип фильтра.
  const SearchFilterChip({
    required this.label,
    required this.isActive,
    required this.onTap,
    super.key,
  });

  /// Название фильтра.
  final String label;

  /// Фильтр активен.
  final bool isActive;

  /// Обработчик нажатия.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? context.colors.brand : context.colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? context.colors.brand : context.colors.border,
            width: isActive ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : context.colors.textSecondary,
              ),
            ),
            if (isActive) ...[
              const SizedBox(width: 4),
              const Icon(Icons.close, size: 14, color: Colors.white),
            ],
          ],
        ),
      ),
    );
  }
}
