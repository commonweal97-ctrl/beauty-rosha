import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_spacing.dart';
import 'package:beauty_rosha/core/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Секция с заголовком и содержимым.
///
/// Использование:
///   AppSection(
///     title: 'Уведомления',
///     child: AppCard(child: Text('...')),
///   )
class AppSection extends StatelessWidget {
  /// Создаёт [AppSection].
  const AppSection({
    required this.child,
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    this.margin = const EdgeInsets.only(bottom: AppSpacing.md),
    this.spacing = AppSpacing.sm,
  });

  /// Секция без заголовка (просто отступ)
  const AppSection.plain({
    required this.child,
    super.key,
    this.margin = const EdgeInsets.only(bottom: AppSpacing.md),
  }) : title = null,
       subtitle = null,
       trailing = null,
       spacing = 0;

  /// Заголовок секции. Если null — заголовок не показывается
  final String? title;

  /// Подзаголовок (мелкий серый текст под заголовком)
  final String? subtitle;

  /// Содержимое
  final Widget child;

  /// Виджет справа от заголовка (кнопка "Показать все" и т.п.)
  final Widget? trailing;

  /// Внешний отступ
  final EdgeInsets margin;

  /// Расстояние между заголовком и содержимым
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (title == null) {
      return Padding(padding: margin, child: child);
    }

    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title!,
                        style: AppTypography.h4.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: AppTypography.caption.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          SizedBox(height: spacing),
          // Содержимое
          child,
        ],
      ),
    );
  }
}
