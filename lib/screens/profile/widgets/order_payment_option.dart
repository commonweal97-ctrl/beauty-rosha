import 'package:beauty_rosha/core/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Карточка выбора способа оплаты (иконка, название, подзаголовок, тап).
class OrderPaymentOption extends StatelessWidget {
  /// Создаёт карточку.
  const OrderPaymentOption({
    required this.iconPath,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  /// Путь к иконке (.png — Image.asset, иначе SvgPicture).
  final String iconPath;

  /// Заголовок.
  final String title;

  /// Подзаголовок.
  final String subtitle;

  /// Обработчик нажатия.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isPng = iconPath.endsWith('.png');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: context.colors.surfaceAlt),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: context.colors.brandLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: isPng
                    ? Image.asset(
                        iconPath,
                        width: 28,
                        height: 28,
                        fit: BoxFit.contain,
                      )
                    : SvgPicture.asset(
                        iconPath,
                        width: 28,
                        height: 28,
                        colorFilter: ColorFilter.mode(
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.white
                              : Colors.black,
                          BlendMode.srcIn,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: context.colors.textDisabled),
          ],
        ),
      ),
    );
  }
}
