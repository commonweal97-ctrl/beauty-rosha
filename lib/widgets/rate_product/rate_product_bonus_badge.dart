import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/bonus_logo_icon.dart';
import 'package:material_ui/material_ui.dart';

/// Бейдж с количеством бонусов за отзыв.
class RateProductBonusBadge extends StatelessWidget {
  /// Создаёт бейдж бонусов.
  const RateProductBonusBadge({
    required this.bonus,
    required this.isActive,
    super.key,
  });

  /// Количество бонусов.
  final int bonus;

  /// Активирован ли бонус.
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? context.colors.brandLight : context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive
              ? context.colors.brand.withValues(alpha: 0.3)
              : context.colors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BonusLogoIcon(size: 28),
          const SizedBox(width: 4),
          Text(
            '+$bonus бонусов',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isActive ? context.colors.brand : context.colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
