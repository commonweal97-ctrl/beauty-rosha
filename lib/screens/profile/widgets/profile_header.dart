import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/user.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/screens/profile/widgets/blink_cat_avatar.dart';
import 'package:beauty_rosha/widgets/common/support_icon_with_badge.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Хедер профиля: аватар, имя, «Данные и настройки», поддержка, уведомления.
///
/// Вынесен из `profile_screen.dart` (SSOT).
///
/// Используется в ProfileSkeleton и на экране профиля.
/// Колбэки навигации передаются снаружи (виджет не знает про роутинг).
class ProfileHeader extends StatelessWidget {
  /// Создаёт [ProfileHeader].
  const ProfileHeader({
    required this.user,
    required this.notifications,
    required this.topPadding,
    required this.onTapSettings,
    required this.onTapSupport,
    required this.onTapNotifications,
    super.key,
  });

  /// Пользователь (имя, аватар).
  final User user;

  /// Провайдер уведомлений (бейдж на колокольчике).
  final NotificationProvider notifications;

  /// Отступ сверху (статус-бар).
  final double topPadding;

  /// Тап по хедеру (переход в настройки).
  final VoidCallback onTapSettings;

  /// Тап по иконке поддержки.
  final VoidCallback onTapSupport;

  /// Тап по колокольчику.
  final VoidCallback onTapNotifications;

  @override
  Widget build(BuildContext context) {
    final name = user.name ?? '';
    final avatarUrl = user.avatar;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(24),
            bottomRight: Radius.circular(24),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: EdgeInsets.only(top: topPadding),
        child: GestureDetector(
          onTap: onTapSettings,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            child: Row(
              children: [
                _buildAvatar(context, avatarUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name.isNotEmpty ? name : 'Пользователь',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Данные и настройки',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.colors.brand,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildSupportButton(context),
                const SizedBox(width: 8),
                _buildNotificationsButton(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context, String? avatarUrl) {
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AppCachedImage(
          imageUrl: avatarUrl,
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          placeholder: (_, _) => Container(
            width: 48,
            height: 48,
            color: context.colors.brandLight,
          ),
          errorWidget: (_, _, _) => const BlinkCatAvatar(),
        ),
      );
    }
    return const BlinkCatAvatar();
  }

  Widget _buildSupportButton(BuildContext context) => GestureDetector(
    onTap: onTapSupport,
    child: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: SupportIconWithBadge(
          size: 20,
          padding: 0,
          color: context.colors.textPrimary,
        ),
      ),
    ),
  );

  Widget _buildNotificationsButton(BuildContext context) {
    final unread = notifications.unreadCount;
    return GestureDetector(
      onTap: onTapNotifications,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.colors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/kolokol.svg',
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                  context.colors.textPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          if (unread > 0)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: context.colors.brand,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                child: Center(
                  child: Text(
                    unread > 99 ? '99+' : '$unread',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
