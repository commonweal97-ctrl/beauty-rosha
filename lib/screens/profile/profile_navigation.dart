// lib/screens/profile/profile_navigation.dart
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/notifications/notifications_screen.dart';
import 'package:beauty_rosha/screens/profile/settings_screen.dart';
import 'package:beauty_rosha/screens/profile/support_screen.dart';
import 'package:beauty_rosha/screens/service/service_screen.dart';
import 'package:beauty_rosha/widgets/bonus_history_popup.dart';
import 'package:beauty_rosha/widgets/qr_popup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Навигация экрана профиля с проверкой авторизации.
class ProfileNavigation {
  /// Открывает экран только для авторизованного пользователя.
  static void openRestricted(BuildContext context, Widget screen) {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      MainShell.push<void>(context, const LoginScreen());
      return;
    }
    MainShell.push<void>(context, screen);
  }

  /// История бонусов.
  static void openBonusHistory(BuildContext context) {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      MainShell.push<void>(context, const LoginScreen());
      return;
    }
    BonusHistoryPopup.show(context);
  }

  /// Уведомления.
  static void openNotifications(BuildContext context) {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      MainShell.push<void>(context, const LoginScreen());
      return;
    }
    MainShell.push<void>(context, const NotificationsScreen());
  }

  /// Поддержка.
  static void openSupport(BuildContext context) {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      MainShell.push<void>(context, const LoginScreen());
      return;
    }
    MainShell.push<void>(context, const SupportScreen());
  }

  /// Настройки.
  static void openSettings(BuildContext context) {
    MainShell.push<void>(context, const SettingsScreen());
  }

  /// QR-карта.
  static void openCardPopup(BuildContext context) {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      MainShell.push<void>(context, const LoginScreen());
      return;
    }
    QrPopup.show(context);
  }

  /// Тап по баннеру профиля.
  static void openBanner(BuildContext context, String? linkUrl) {
    if (linkUrl == null || linkUrl.isEmpty) return;
    final uri = Uri.tryParse(linkUrl);
    if (uri == null) return;
    if (linkUrl.contains('/service')) {
      openRestricted(context, const ServiceScreen());
      return;
    }
    launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
