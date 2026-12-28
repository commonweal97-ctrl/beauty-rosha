import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Поле поиска города в CityPicker.
class CityPickerSearchField extends StatelessWidget {
  /// Создаёт поле поиска.
  const CityPickerSearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
    super.key,
  });

  /// Контроллер текста поиска.
  final TextEditingController controller;

  /// Фокус поля поиска.
  final FocusNode focusNode;

  /// Изменение текста поиска.
  final ValueChanged<String> onChanged;

  /// Очистка поиска.
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: colors.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: focusNode.hasFocus
                ? colors.brand.withValues(alpha: 0.45)
                : colors.border.withValues(alpha: 0.65),
            width: 1.2,
          ),
        ),
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          textInputAction: TextInputAction.search,
          onChanged: onChanged,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: colors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: 'Найти город или населённый пункт',
            hintStyle: TextStyle(
              color: colors.textMuted,
              fontSize: 15,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: focusNode.hasFocus ? colors.brand : colors.textMuted,
              size: 20,
            ),
            suffixIcon: controller.text.isNotEmpty
                ? IconButton(
                    onPressed: onClear,
                    icon: Icon(
                      Icons.cancel_rounded,
                      color: colors.textMuted,
                      size: 18,
                    ),
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 13,
              horizontal: 4,
            ),
          ),
        ),
      ),
    );
  }
}
