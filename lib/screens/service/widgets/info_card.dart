import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Информационная карточка услуги (заголовок, описание, цена, примечание).
class InfoCard extends StatelessWidget {
  /// Создаёт карточку.
  const InfoCard({
    required this.title,
    required this.subtitle,
    required this.price,
    this.note,
    super.key,
  });

  /// Заголовок.
  final String title;

  /// Описание.
  final String subtitle;

  /// Цена.
  final String price;

  /// Примечание (опционально).
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: context.colors.textMuted),
          ),
          const SizedBox(height: 6),
          Text(
            price,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.colors.brand,
            ),
          ),
          if (note != null)
            Text(
              note!,
              style: TextStyle(
                fontSize: 11,
                color: context.colors.textDisabled,
              ),
            ),
        ],
      ),
    );
  }
}
