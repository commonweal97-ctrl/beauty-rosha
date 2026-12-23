// lib/widgets/pickup/pickup_zoom_btn.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Кнопка зума карты ПВЗ (1:1 из pickup_map_screen).
class PickupZoomBtn extends StatelessWidget {
  /// Создаёт кнопку.
  const PickupZoomBtn(this.icon, this.onTap, {super.key});

  /// Иконка.
  final IconData icon;

  /// Колбэк.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        child: Icon(icon, size: 22, color: context.colors.textPrimary),
      ),
    );
  }
}
