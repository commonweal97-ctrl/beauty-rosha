import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Разделитель дат в чате поддержки («Сегодня», «Вчера», «5 дек»).
class DateDivider extends StatelessWidget {
  /// Создаёт разделитель.
  const DateDivider({required this.date, super.key});

  /// Дата (строка из БД, 'YYYY-MM-DD HH:MM:SS').
  final String date;

  @override
  Widget build(BuildContext context) {
    String label;
    try {
      final d = DateTime.parse(date.replaceFirst(' ', 'T'));
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final msgDate = DateTime(d.year, d.month, d.day);
      final diff = today.difference(msgDate).inDays;

      if (diff == 0) {
        label = 'Сегодня';
      } else if (diff == 1) {
        label = 'Вчера';
      } else {
        const months = [
          'янв',
          'фев',
          'мар',
          'апр',
          'мая',
          'июн',
          'июл',
          'авг',
          'сен',
          'окт',
          'ноя',
          'дек',
        ];
        label = '${d.day} ${months[d.month - 1]}';
        if (d.year != now.year) label += ' ${d.year}';
      }
    } on Exception catch (_) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(child: Divider(color: context.colors.border)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: context.colors.textMuted,
              ),
            ),
          ),
          Expanded(child: Divider(color: context.colors.border)),
        ],
      ),
    );
  }
}
