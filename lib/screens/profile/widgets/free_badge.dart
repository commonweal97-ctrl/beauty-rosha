// lib/screens/profile/widgets/free_badge.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Бейдж «Бесплатно» (доставка).
class FreeBadge extends StatelessWidget {
  /// Создаёт бейдж.
  const FreeBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: context.colors.successBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'Бесплатно',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: context.colors.successText,
        ),
      ),
    );
  }
}
