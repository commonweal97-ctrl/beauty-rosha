import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:material_ui/material_ui.dart';

/// Кнопка «−/+» количества товара в корзине.
class CartQtyButton extends StatelessWidget {
  /// Создаёт кнопку.
  const CartQtyButton({required this.icon, required this.onTap, super.key});

  /// Иконка (add/remove).
  final IconData icon;

  /// Действие.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticService.light();
        onTap();
      },
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 18, color: context.colors.textSecondary),
      ),
    );
  }
}
