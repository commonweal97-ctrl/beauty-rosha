import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Блок 3 шита «Подели»: частые вопросы и ответы.
class PodeliFaqBlock extends StatelessWidget {
  /// Создаёт блок FAQ.
  const PodeliFaqBlock({required this.items, super.key});

  /// Пары «вопрос — ответ».
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Частые вопросы',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          ...items.map((f) => _buildFaqItem(context, f.$1, f.$2)),
        ],
      ),
    );
  }

  Widget _buildFaqItem(BuildContext context, String question, String answer) {
    return Material(
      color: Colors.transparent,
      child: Theme(
        data: ThemeData(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 12),
          title: Text(
            question,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
          trailing: Icon(
            Icons.keyboard_arrow_down,
            color: context.colors.textMuted,
          ),
          children: [
            Text(
              answer,
              style: TextStyle(
                fontSize: 13,
                color: context.colors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
