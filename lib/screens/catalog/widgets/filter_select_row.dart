import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Строка выбора значения фильтра (переход на отдельный экран).
class FilterSelectRow extends StatelessWidget {
  /// Создаёт строку фильтра.
  const FilterSelectRow({
    required this.title,
    required this.value,
    required this.onTap,
    super.key,
  });

  /// Заголовок фильтра.
  final String title;

  /// Выбранное значение (если есть).
  final String? value;

  /// Открывает экран выбора.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
            Row(
              children: [
                if (value != null && value!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(
                      value!,
                      style: TextStyle(
                        fontSize: 14,
                        color: context.colors.brand,
                      ),
                    ),
                  ),
                Icon(Icons.chevron_right, color: context.colors.textMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
