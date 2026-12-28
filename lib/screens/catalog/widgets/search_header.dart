// lib/screens/catalog/widgets/search_header.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Верхняя панель экрана поиска.
class SearchHeader extends StatelessWidget {
  /// Создаёт панель поиска.
  const SearchHeader({
    required this.searchController,
    required this.searchFocus,
    required this.onChanged,
    required this.onSubmitted,
    super.key,
  });

  /// Контроллер поля поиска.
  final TextEditingController searchController;

  /// Фокус поля поиска.
  final FocusNode searchFocus;

  /// Текст изменён.
  final ValueChanged<String> onChanged;

  /// Поиск отправлен.
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: context.colors.brand),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: searchController,
                    focusNode: searchFocus,
                    autofocus: true,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    style: TextStyle(
                      color: context.colors.textPrimary,
                      fontSize: 18,
                    ),
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      hintText: 'Поиск по товарам...',
                      hintStyle: TextStyle(
                        color: context.colors.textDisabled,
                        fontSize: 15,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: context.colors.textMuted,
                        size: 22,
                      ),
                      suffixIcon: searchController.text.isNotEmpty
                          ? GestureDetector(
                              onTap: () {
                                searchController.clear();
                                onChanged('');
                              },
                              child: Icon(
                                Icons.close,
                                color: context.colors.textMuted,
                                size: 20,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              // Ozon-fix: кнопка «Отменить» (справа, как WB)
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text(
                  'Отменить',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
