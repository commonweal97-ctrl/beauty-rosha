import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/theme_provider.dart';
import 'package:beauty_rosha/screens/profile/notification_settings_screen.dart';
import 'package:beauty_rosha/screens/profile/security_screen.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/clear_cache_dialog.dart';
import 'package:beauty_rosha/screens/profile/settings/widgets/currency_picker_sheet.dart';
import 'package:beauty_rosha/widgets/common/index.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Список настроек: кэш, уведомления, валюта, тема, безопасность, вибрация.
class SettingsList extends StatelessWidget {
  /// Создаёт список настроек.
  const SettingsList({
    required this.vibrationEnabled,
    required this.onToggleVibration,
    required this.onClearCache,
    required this.onCurrencyChanged,
    super.key,
  });

  /// Включена ли вибрация.
  final bool vibrationEnabled;

  /// Переключатель вибрации.
  final ValueChanged<bool> onToggleVibration;

  /// Очистка кэша (после подтверждения).
  final Future<void> Function() onClearCache;

  /// Смена валюты (после выбора).
  final Future<void> Function(String currency) onCurrencyChanged;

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

  @override
  Widget build(BuildContext context) {
    final currencyProvider = context.watch<CurrencyProvider>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () async {
                final confirmed = await showClearCacheDialog(context) ?? false;
                if (confirmed && context.mounted) {
                  await onClearCache();
                }
              },
              icon: const Icon(Icons.cleaning_services_outlined, size: 20),
              label: const Text(
                'Очистить кэш',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.colors.brand,
                side: BorderSide(color: context.colors.brand, width: 1.5),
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
                    builder: (_) => const NotificationSettingsScreen(),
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
                      fontSize: _isCustomFont(currencyProvider.currency)
                          ? 22
                          : 16,
                      fontWeight: FontWeight.w600,
                      color: context.colors.brand,
                      fontFamily: _isCustomFont(currencyProvider.currency)
                          ? 'NBRB'
                          : null,
                    ),
                  ),
                  onTap: () async {
                    final currency = await showCurrencyPicker(context);
                    if (currency != null && context.mounted) {
                      await onCurrencyChanged(currency);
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
                  context.read<ThemeProvider>().setMode(modes.first);
                },
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                MaterialPageRoute<void>(builder: (_) => const SecurityScreen()),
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
                    value: vibrationEnabled,
                    onChanged: onToggleVibration,
                    activeThumbColor: context.colors.brand,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
