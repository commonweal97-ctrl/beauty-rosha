// lib/widgets/product/product_variant_buttons.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:material_ui/material_ui.dart';

/// Кнопки переключения объёма (как на WB).
/// Показываются только если [variants].length >= 2.
class ProductVariantButtons extends StatelessWidget {
  /// Создаёт [ProductVariantButtons].
  const ProductVariantButtons({
    required this.variants,
    required this.currentId,
    required this.onSelect,
    super.key,
  });

  /// Варианты (объём/цвет).
  final List<VariantItem> variants;

  /// Выбранный вариант.
  final int currentId;

  /// Колбэк выбора варианта.
  final void Function(VariantItem variant) onSelect;

  @override
  Widget build(BuildContext context) {
    if (variants.length < 2) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colors = context.colors;
    final activeColor = colors.brand;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: variants.map((v) {
            final isActive = v.id == currentId;
            final disabled = !v.inStock && !isActive;

            final borderColor = isActive
                ? activeColor
                : (disabled ? colors.textDisabled : colors.border);
            final bgColor = isActive
                ? activeColor.withValues(alpha: 0.08)
                : Colors.transparent;
            final textColor = isActive
                ? activeColor
                : (disabled ? colors.textDisabled : colors.textPrimary);

            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: (isActive || disabled) ? null : () => onSelect(v),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  border: Border.all(
                    color: borderColor,
                    width: isActive ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  v.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: textColor,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 4),
        Text(
          'Объем товара',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
        ),
      ],
    );
  }
}
