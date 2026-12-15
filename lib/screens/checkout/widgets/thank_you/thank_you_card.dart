import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/profile/orders_screen.dart';
import 'package:flutter/material.dart';

/// Карточка «Спасибо за заказ» (иконка + заголовок + подзаголовок +
/// фото + ссылка).
class ThankYouCard extends StatelessWidget {
  /// Создаёт карточку.
  const ThankYouCard({
    required this.titleText,
    required this.subtitleText,
    required this.iconBgColor,
    required this.iconData,
    required this.showContent,
    required this.orderImages,
    super.key,
  });

  /// Заголовок.
  final String titleText;

  /// Подзаголовок.
  final String subtitleText;

  /// Цвет фона иконки.
  final Color iconBgColor;

  /// Иконка.
  final IconData iconData;

  /// Показывать контент (анимация появления).
  final bool showContent;

  /// Фото товаров заказа.
  final List<String> orderImages;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: showContent ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 400),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    iconData,
                    color: const Color(0xFF15803D),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titleText,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitleText,
                        style: TextStyle(
                          fontSize: 15,
                          color: context.colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (orderImages.isNotEmpty) ...[
              const SizedBox(height: 16),
              SizedBox(
                height: 80,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: orderImages.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 60,
                      height: 80,
                      decoration: BoxDecoration(
                        color: context.colors.surfaceAlt,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Image.network(
                        orderImages[i],
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            Container(color: context.colors.surfaceAlt),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                Navigator.of(context).pop();
                MainShell.popToRootAndSwitchTab(context, 3);
                MainShell.push<void>(context, const OrdersScreen());
              },
              child: Text(
                'Следите за статусом и доставкой в заказах →',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: context.colors.brand,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
