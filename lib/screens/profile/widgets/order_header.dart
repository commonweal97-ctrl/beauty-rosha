import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/profile/support_screen.dart';
import 'package:beauty_rosha/widgets/common/support_icon_with_badge.dart';
import 'package:material_ui/material_ui.dart';

/// Шапка экрана «Заказ»: назад, заголовок, поддержка.
class OrderHeader extends StatelessWidget {
  /// Создаёт [OrderHeader].
  const OrderHeader({
    required this.topPadding,
    required this.title,
    required this.subtitle,
    super.key,
  });

  /// Отступ сверху (safe area / status bar).
  final double topPadding;

  /// Заголовок.
  final String title;

  /// Подзаголовок (пустой — скрыт).
  final String subtitle;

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
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () =>
                    MainShell.push<void>(context, const SupportScreen()),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: SupportIconWithBadge(
                      color: context.colors.textPrimary,
                      padding: 0,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
