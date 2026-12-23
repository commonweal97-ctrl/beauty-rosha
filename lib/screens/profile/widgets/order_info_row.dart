import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Строка «label — value» в карточке заказа (график, телефон, ...).
class OrderInfoRow extends StatelessWidget {
  /// Создаёт [OrderInfoRow].
  const OrderInfoRow({required this.label, required this.value, super.key});

  /// Подпись слева.
  final String label;

  /// Значение справа.
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: context.colors.textPrimary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(fontSize: 14),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
