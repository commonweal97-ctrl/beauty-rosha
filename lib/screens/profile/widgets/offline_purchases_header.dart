import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Верхняя панель экрана офлайн-покупок.
class OfflinePurchasesHeader extends StatelessWidget {
  /// Создаёт шапку.
  const OfflinePurchasesHeader({
    required this.topPadding,
    required this.onBack,
    super.key,
  });

  /// Верхний отступ (safe area).
  final double topPadding;

  /// Закрывает экран.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      child: Container(
        padding: EdgeInsets.only(top: topPadding, bottom: 4),
        color: context.colors.surface,
        child: Row(
          children: [
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(
                Icons.arrow_back,
                color: context.colors.error,
                size: 22,
              ),
              onPressed: onBack,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            ),
            Expanded(
              child: Text(
                'Офлайн покупки',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }
}
