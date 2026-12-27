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
import 'package:beauty_rosha/providers/user_provider.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/danger_zone.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/profile_header.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/settings_back_button.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/settings_list.dart';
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
                        ProfileHeader(
                          initials: initials,
                          name: authUser.name ?? 'Пользователь',
                          phone: displayPhone,
                          email: displayEmail,
                        ),
                        SettingsList(
                          vibrationEnabled: _vibrationEnabled,
                          onToggleVibration: _toggleVibration,
                          onClearCache: _clearCache,
                          onCurrencyChanged: _setCurrency,
                        ),
                        const DangerZone(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SettingsBackButton(topPadding: topPadding),
        ],
      ),
    );
  }
}
