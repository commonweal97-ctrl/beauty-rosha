import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/user_provider.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/email_change_sheet.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/name_change_sheet.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/phone_change_sheet.dart';
import 'package:beauty_rosha/widgets/common/index.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Карточка профиля: аватар, имя, телефон, email.
class ProfileHeader extends StatelessWidget {
  /// Создаёт карточку.
  const ProfileHeader({
    required this.initials,
    required this.name,
    required this.phone,
    required this.email,
    super.key,
  });

  /// Инициал имени.
  final String initials;

  /// Имя (или «Пользователь»).
  final String name;

  /// Телефон (или «Не указан»).
  final String phone;

  /// Email (или «Не указан»).
  final String email;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: AppCard.large(
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: context.colors.brandLight,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Center(
                child: Text(
                  initials,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: context.colors.brand,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => showNameChangeSheet(
                context,
                initialName: context.read<AuthProvider>().user.name ?? '',
              ),
              behavior: HitTestBehavior.opaque,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: context.colors.textMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => showPhoneChangeSheet(
                context,
                currentPhone: context.read<UserProvider>().phone,
              ),
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.phone_android_outlined,
                      size: 20,
                      color: context.colors.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            phone.isNotEmpty ? phone : 'Не указан',
                            style: TextStyle(
                              fontSize: 15,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Нажмите для смены',
                            style: TextStyle(
                              fontSize: 11,
                              color: context.colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => showEmailChangeSheet(
                context,
                currentEmail: context.read<UserProvider>().email,
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.email_outlined,
                      size: 20,
                      color: context.colors.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        email.isNotEmpty ? email : 'Не указан',
                        style: TextStyle(
                          fontSize: 15,
                          color: context.colors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: context.colors.textDisabled,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
