import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Верхняя панель экрана поддержки.
class SupportHeader extends StatelessWidget {
  /// Создаёт шапку.
  const SupportHeader({
    required this.topPadding,
    required this.onBack,
    required this.onCreate,
    super.key,
  });

  /// Верхний отступ (safe area).
  final double topPadding;

  /// Закрывает экран.
  final VoidCallback onBack;

  /// Открывает создание обращения.
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      child: Container(
        padding: EdgeInsets.only(top: topPadding, bottom: 4),
        color: context.colors.surface,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                'Поддержка',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: IconButton(
                    icon: Icon(
                      Icons.arrow_back,
                      color: context.colors.error,
                      size: 22,
                    ),
                    onPressed: onBack,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 40,
                      minHeight: 40,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton.icon(
                    onPressed: onCreate,
                    icon: Icon(
                      Icons.add,
                      color: context.colors.brand,
                      size: 20,
                    ),
                    label: Text(
                      'Создать',
                      style: TextStyle(
                        color: context.colors.brand,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
