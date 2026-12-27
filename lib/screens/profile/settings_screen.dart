// lib/screens/profile/settings_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/providers/theme_provider.dart';
import 'package:beauty_rosha/providers/user_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/profile/notification_settings_screen.dart';
import 'package:beauty_rosha/screens/profile/security_screen.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/clear_cache_dialog.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/currency_picker_sheet.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/delete_confirmation_dialog.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/email_change_sheet.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/name_change_sheet.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/phone_change_sheet.dart';
import 'package:beauty_rosha/widgets/common/index.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Настройки профиля.
class SettingsScreen extends StatefulWidget {
  /// Создаёт экран.
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _logTag = 'SettingsScreen';

  bool _vibrationEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserProvider>().loadUserData();
    });
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _vibrationEnabled = prefs.getBool('vibration_enabled') ?? true;
    });
  }

  Future<void> _setCurrency(String currency) async {
    await context.read<CurrencyProvider>().setCurrency(currency);
    if (!mounted) return;
    // SSOT: bonus_rate перезагрузить под новую валюту (1 бонус = 0.04 BYN).
    unawaited(context.read<BonusProvider>().loadBalance(forceRefresh: true));
    unawaited(context.read<CatalogProvider>().refreshProducts());
    unawaited(context.read<CartProvider>().loadFullCart());
    unawaited(context.read<HomeRecommendationProvider>().refresh());
  }

  Future<void> _toggleVibration(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('vibration_enabled', value);
    if (!mounted) return;
    setState(() => _vibrationEnabled = value);
  }

  String _currencySymbol(String code) {
    switch (code) {
      case 'RUB':
        return '₽';
      case 'BYN':
        return '\u{E901}';
      case 'KZT':
        return '₸';
      default:
        return code;
    }
  }

  bool _isCustomFont(String code) => code == 'BYN';

  Future<void> _clearCache() async {
    if (!mounted) return;

    final navigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    final authProvider = context.read<AuthProvider>();

    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => Center(
          child: CircularProgressIndicator(color: context.colors.brand),
        ),
      ),
    );

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove('cached_orders_data');
      await prefs.remove('cached_orders_timestamp');
      await prefs.remove('cached_cart_count');
      await prefs.remove('cached_qr_card');

      if (!authProvider.isLoggedIn) {
        await prefs.remove('guest_cart_items');
      }

      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('Кэш успешно очищен'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: context.colors.success,
          duration: const Duration(seconds: 2),
        ),
      );
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'clearCache failed', e, st);
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('Не удалось очистить кэш'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final authProvider = context.watch<AuthProvider>();
    final authUser = authProvider.user;
    final currencyProvider = context.watch<CurrencyProvider>();
    final initials = (authUser.name ?? 'К').substring(0, 1).toUpperCase();

    // Fallback: если UserProvider пусто — берём из AuthProvider
    final displayPhone = userProvider.phone.isNotEmpty
        ? userProvider.phone
        : (authUser.phone ?? '');
    final displayEmail = userProvider.email.isNotEmpty
        ? userProvider.email
        : (authUser.email ?? '');
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: context.colors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: topPadding + 48),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(
                      top: 24,
                      bottom: bottomPadding + 32,
                    ),
                    child: Column(
                      children: [
                        Padding(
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
                                    initialName:
                                        context
                                            .read<AuthProvider>()
                                            .user
                                            .name ??
                                        '',
                                  ),
                                  behavior: HitTestBehavior.opaque,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          authUser.name ?? 'Пользователь',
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
                                    currentPhone: context
                                        .read<UserProvider>()
                                        .phone,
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
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                displayPhone.isNotEmpty
                                                    ? displayPhone
                                                    : 'Не указан',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  color: context
                                                      .colors
                                                      .textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Нажмите для смены',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color:
                                                      context.colors.textMuted,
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
                                    currentEmail: context
                                        .read<UserProvider>()
                                        .email,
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
                                            displayEmail.isNotEmpty
                                                ? displayEmail
                                                : 'Не указан',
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
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final confirmed =
                                    await showClearCacheDialog(context) ??
                                    false;
                                if (confirmed && mounted) {
                                  await _clearCache();
                                }
                              },
                              icon: const Icon(
                                Icons.cleaning_services_outlined,
                                size: 20,
                              ),
                              label: const Text(
                                'Очистить кэш',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: context.colors.brand,
                                side: BorderSide(
                                  color: context.colors.brand,
                                  width: 1.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                backgroundColor: context.colors.surface,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.flat(
                            child: AppListTile(
                              title: 'Уведомления',
                              subtitle: 'Выберите, какие хотите получать',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const NotificationSettingsScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.flat(
                            child: Column(
                              children: [
                                AppListTile(
                                  title: 'Валюта',
                                  subtitle: 'Выберите валюту',
                                  trailing: Text(
                                    _currencySymbol(currencyProvider.currency),
                                    style: TextStyle(
                                      fontSize:
                                          _isCustomFont(
                                            currencyProvider.currency,
                                          )
                                          ? 22
                                          : 16,
                                      fontWeight: FontWeight.w600,
                                      color: context.colors.brand,
                                      fontFamily:
                                          _isCustomFont(
                                            currencyProvider.currency,
                                          )
                                          ? 'NBRB'
                                          : null,
                                    ),
                                  ),
                                  onTap: () async {
                                    final currency = await showCurrencyPicker(
                                      context,
                                    );
                                    if (currency != null && mounted) {
                                      await _setCurrency(currency);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.flat(
                            child: AppListTile(
                              title: 'Тема оформления',
                              subtitle: 'Системная, светлая или тёмная',
                              trailing: SegmentedButton<ThemeMode>(
                                segments: const [
                                  ButtonSegment(
                                    value: ThemeMode.system,
                                    icon: Icon(Icons.brightness_auto, size: 16),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.light,
                                    icon: Icon(Icons.light_mode, size: 16),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.dark,
                                    icon: Icon(Icons.dark_mode, size: 16),
                                  ),
                                ],
                                selected: {context.watch<ThemeProvider>().mode},
                                onSelectionChanged: (modes) {
                                  context.read<ThemeProvider>().setMode(
                                    modes.first,
                                  );
                                },
                                showSelectedIcon: false,
                                style: const ButtonStyle(
                                  visualDensity: VisualDensity.compact,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.flat(
                            child: AppListTile(
                              title: 'Безопасность',
                              subtitle: 'Управление входом, пин-код, пароль',
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const SecurityScreen(),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AppCard.flat(
                            child: Column(
                              children: [
                                AppListTile(
                                  title: 'Вибрация',
                                  subtitle:
                                      'Телефон будет реагировать вибрацией '
                                      'на важные события',
                                  trailing: Switch(
                                    value: _vibrationEnabled,
                                    onChanged: _toggleVibration,
                                    activeThumbColor: context.colors.brand,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: () async {
                                await context.read<AuthProvider>().logout();
                                if (context.mounted) {
                                  Navigator.of(context).pushAndRemoveUntil(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const LoginScreen(),
                                    ),
                                    (route) => false,
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.colors.brand,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Выйти из профиля',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: TextButton(
                              onPressed: () =>
                                  showDeleteConfirmationDialog(context),
                              style: TextButton.styleFrom(
                                foregroundColor: context.colors.textMuted,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Удалить профиль',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              child: Container(
                padding: EdgeInsets.only(top: topPadding, bottom: 4),
                color: context.colors.surface,
                child: Row(
                  children: [
                    const SizedBox(width: 8),
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: context.colors.brand,
                        size: 22,
                      ),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Настройки',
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
            ),
          ),
        ],
      ),
    );
  }
}
