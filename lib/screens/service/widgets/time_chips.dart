import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Чипы выбора времени курьерской доставки.
class TimeChips extends StatelessWidget {
  /// Создаёт чипы времени.
  const TimeChips({
    required this.times,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  /// Доступные слоты (например, '10:00-12:00').
  final List<String> times;

  /// Выбранный слот.
  final String? selected;

  /// Колбэк выбора слота.
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ВРЕМЯ',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.colors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        if (times.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.colors.brandLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'На выбранную дату нет доступных слотов',
              style: TextStyle(fontSize: 12, color: context.colors.brand),
              textAlign: TextAlign.center,
            ),
          )
        else
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: times.map((t) {
                final isSelected = selected == t;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => onSelect(t),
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
                        t.replaceAll('-', ' до '),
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
