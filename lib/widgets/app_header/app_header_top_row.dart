import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/widgets/bonus_logo_icon.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Верхняя строка AppHeader: город, бонусы и уведомления.
class AppHeaderTopRow extends StatelessWidget {
  /// Создаёт верхнюю строку.
  const AppHeaderTopRow({
    required this.city,
    required this.cityKey,
    required this.progress,
    required this.isLoggedIn,
    required this.displayBonus,
    required this.onCityTap,
    required this.onBonusHistoryTap,
    required this.onNotificationsTap,
    super.key,
  });

  /// Текущий город.
  final String city;

  /// Ключ блока города (для spotlight).
  final GlobalKey cityKey;

  /// Прогресс сворачивания хедера (0..1).
  final double progress;

  /// Авторизован ли пользователь.
  final bool isLoggedIn;

  /// Отображаемое значение бонусов.
  final int displayBonus;

  /// Открывает выбор города.
  final VoidCallback onCityTap;

  /// Открывает историю бонусов.
  final VoidCallback onBonusHistoryTap;

  /// Открывает уведомления.
  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
      child: Row(
        children: [
          GestureDetector(
            key: cityKey,
            onTap: onCityTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  city,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color.lerp(
                      Colors.white,
                      context.colors.textPrimary,
                      p,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: Color.lerp(
                    Colors.white70,
                    context.colors.textSecondary,
                    p,
                  ),
                  size: 18,
                ),
              ],
            ),
          ),
          const Spacer(),
          if (isLoggedIn)
            Consumer<BonusProvider>(
              builder: (context, bonusProvider, _) {
                return GestureDetector(
                  onTap: bonusProvider.isLoaded ? onBonusHistoryTap : null,
                  child: Container(
                    height: 32,
                    width: 75,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: bonusProvider.isLoaded
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const BonusLogoIcon(),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    '$displayBonus',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFDD1847),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.visible,
                                  ),
                                ),
                              ],
                            )
                          : SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: const Color(
                                  0xFFDD1847,
                                ).withValues(alpha: 0.5),
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(width: 6),
          Consumer<NotificationProvider>(
            builder: (context, notif, child) {
              final unreadCount = notif.unreadCount;
              return GestureDetector(
                onTap: onNotificationsTap,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: unreadCount > 0
                        ? Color.lerp(
                            Colors.white.withValues(alpha: 0.25),
                            context.colors.brand.withValues(alpha: 0.1),
                            p,
                          )
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/kolokol.svg',
                        width: 22,
                        height: 22,
                        colorFilter: ColorFilter.mode(
                          Color.lerp(
                            Colors.white,
                            context.colors.textPrimary,
                            p,
                          )!,
                          BlendMode.srcIn,
                        ),
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          top: -8,
                          right: -4,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF3B30),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Color.lerp(
                                  context.colors.brand,
                                  Colors.white,
                                  p,
                                )!,
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                unreadCount > 99 ? '99' : '$unreadCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
