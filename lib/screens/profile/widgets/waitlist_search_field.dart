import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Поле поиска товаров в листе ожидания.
class WaitlistSearchField extends StatelessWidget {
  /// Создаёт поле поиска.
  const WaitlistSearchField({
    required this.controller,
    required this.onRefresh,
    super.key,
  });

  /// Контроллер текста поиска.
  final TextEditingController controller;

  /// Перезагружает список с первой страницы.
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.colors.surfaceAlt),
        ),
        child: TextField(
          controller: controller,
          onSubmitted: (value) => onRefresh(),
          onChanged: (value) {
            if (value.isEmpty) {
              onRefresh();
            }
          },
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: 'Название, артикул, бренд, цвет',
            hintStyle: TextStyle(
              color: context.colors.textDisabled,
              fontSize: 14,
            ),
            prefixIcon: Icon(
              Icons.search,
              color: context.colors.textMuted,
              size: 22,
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            suffixIcon: controller.text.isNotEmpty
                ? GestureDetector(
                    onTap: () {
                      controller.clear();
                      onRefresh();
                    },
                    child: Icon(
                      Icons.close,
                      size: 18,
                      color: context.colors.textMuted,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
