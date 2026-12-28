// lib/screens/product/widgets/product_reviews_header.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Верхняя часть экрана отзывов: заголовок, поиск и фильтры.
class ProductReviewsHeader extends StatelessWidget {
  /// Создаёт хедер отзывов.
  const ProductReviewsHeader({
    required this.countLabel,
    required this.searchController,
    required this.onSubmittedSearch,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.sortLabel,
    required this.isSortActive,
    required this.onSortTap,
    required this.onlyWithMedia,
    required this.onOnlyWithMediaChanged,
    super.key,
  });

  /// Подпись количества отзывов.
  final String countLabel;

  /// Контроллер поиска.
  final TextEditingController searchController;

  /// Поиск отправлен.
  final ValueChanged<String> onSubmittedSearch;

  /// Текст поиска изменён.
  final ValueChanged<String> onSearchChanged;

  /// Очистить поиск.
  final VoidCallback onClearSearch;

  /// Подпись сортировки.
  final String sortLabel;

  /// Сортировка отличается от «Новые».
  final bool isSortActive;

  /// Открыть сортировку.
  final VoidCallback onSortTap;

  /// Включён фильтр «Только с фото и видео».
  final bool onlyWithMedia;

  /// Изменение фильтра «Только с фото и видео».
  final ValueChanged<bool> onOnlyWithMediaChanged;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: context.colors.surface,
          padding: EdgeInsets.only(top: topPadding, bottom: 12),
          child: Row(
            children: [
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  Icons.arrow_back,
                  color: context.colors.error,
                  size: 22,
                ),
                onPressed: () => Navigator.pop(context),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      'Оценки и отзывы',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    Text(
                      countLabel,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
        Container(
          color: context.colors.surface,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: context.colors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.colors.border),
            ),
            child: TextField(
              controller: searchController,
              onSubmitted: onSubmittedSearch,
              onChanged: onSearchChanged,
              style: const TextStyle(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Поиск по отзывам...',
                hintStyle: TextStyle(
                  color: context.colors.textMuted,
                  fontSize: 14,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: context.colors.textMuted,
                  size: 22,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                suffixIcon: searchController.text.isNotEmpty
                    ? GestureDetector(
                        onTap: onClearSearch,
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
        ),
        Container(
          color: context.colors.surface,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: onSortTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSortActive
                        ? context.colors.brand
                        : context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSortActive
                          ? context.colors.brand
                          : context.colors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        sortLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: isSortActive
                              ? Colors.white
                              : context.colors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down,
                        size: 16,
                        color: isSortActive
                            ? Colors.white
                            : context.colors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => onOnlyWithMediaChanged(!onlyWithMedia),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: onlyWithMedia
                        ? context.colors.brandLight
                        : context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: onlyWithMedia
                          ? context.colors.brand
                          : context.colors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: Checkbox(
                          value: onlyWithMedia,
                          onChanged: (v) => onOnlyWithMediaChanged(v ?? false),
                          activeColor: context.colors.brand,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Только с фото и видео',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: onlyWithMedia
                              ? context.colors.brand
                              : context.colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
