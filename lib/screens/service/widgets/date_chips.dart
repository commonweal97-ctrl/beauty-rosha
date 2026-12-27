import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:material_ui/material_ui.dart';

/// Чипы выбора даты курьерской доставки.
class DateChips extends StatelessWidget {
  /// Создаёт чипы дат.
  const DateChips({
    required this.dates,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  /// Даты: [{'value': ..., 'chip_label': ...}].
  final List<Map<String, dynamic>> dates;

  /// Выбранная дата (value).
  final String? selected;

  /// Колбэк выбора даты.
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ДАТА',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.colors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: dates.map((d) {
              final value = asString(d['value']) ?? '';
              final isSelected = selected == d['value'];
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () => onSelect(value),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? context.colors.brandLight
                          : context.colors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? context.colors.brand
                            : context.colors.border,
                        width: 2,
                      ),
                    ),
                    child: Text(
                      asString(d['chip_label']) ?? '',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? context.colors.brand
                            : context.colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
