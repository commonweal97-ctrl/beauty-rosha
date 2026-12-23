import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/color_utils.dart';
import 'package:material_ui/material_ui.dart';

/// Статус заказа (пилюля): текст/цвет/класс — с сервера (SSOT, правило 120).
/// Fallback по [isPaid] — только для старых данных без полей статуса.
class OrderStatusPill extends StatelessWidget {
  /// Создаёт [OrderStatusPill].
  const OrderStatusPill({
    required this.text,
    required this.isPaid,
    this.color,
    this.statusClass,
    super.key,
  });

  /// Текст статуса.
  final String text;

  /// Оплачен ли заказ (fallback для старых данных без color).
  final bool isPaid;

  /// Цвет статуса с сервера (hex, SSOT, правило 120; null — старые данные).
  final String? color;

  /// Класс статуса с сервера (paid/awaiting/cancelled/processing; null — старые данные).
  final String? statusClass;

  @override
  Widget build(BuildContext context) {
    // SSOT (правило 120): цвет — с сервера (status_color).
    // Fallback — старые данные.
    final serverColor = color != null ? hexToColor(color) : null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fallbackFg = isDark
        ? (isPaid ? AppColors.dark.successText : AppColors.dark.warningText)
        : (isPaid ? const Color(0xFF2E7D32) : const Color(0xFFF57F17));
    final displayFg = serverColor != null
        ? readableOnSurface(context, serverColor)
        : fallbackFg;
    final displayBg = displayFg.withValues(alpha: 0.12);
    // Иконка — по классу статуса с сервера (SSOT). Fallback — старые данные.
    final icon = switch (statusClass) {
      'paid' => Icons.check_circle_rounded,
      'awaiting' => Icons.schedule_rounded,
      'cancelled' => Icons.cancel_rounded,
      'processing' => Icons.autorenew_rounded,
      _ => isPaid ? Icons.check_circle_rounded : Icons.schedule_rounded,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: displayBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: displayFg),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: displayFg,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
