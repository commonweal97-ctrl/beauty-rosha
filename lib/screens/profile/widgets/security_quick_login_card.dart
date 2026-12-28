import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Карточка быстрого входа (PIN и биометрия).
class SecurityQuickLoginCard extends StatelessWidget {
  /// Создаёт карточку быстрого входа.
  const SecurityQuickLoginCard({
    required this.hasPin,
    required this.hasBiometric,
    required this.biometricInProgress,
    required this.onPinChanged,
    required this.onBiometricChanged,
    super.key,
  });

  /// Подключён ли PIN.
  final bool hasPin;

  /// Подключена ли биометрия.
  final bool hasBiometric;

  /// Идёт ли биометрическая аутентификация.
  final bool biometricInProgress;

  /// Переключает PIN.
  final ValueChanged<bool> onPinChanged;

  /// Переключает биометрию.
  final ValueChanged<bool>? onBiometricChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Быстрый вход',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dialpad),
            title: const Text(
              'PIN-код',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              hasPin ? '✓ Подключен' : 'Не подключен',
              style: TextStyle(
                fontSize: 13,
                color: hasPin
                    ? context.colors.success
                    : context.colors.textMuted,
              ),
            ),
            value: hasPin,
            onChanged: onPinChanged,
            activeThumbColor: context.colors.brand,
          ),
          const Divider(height: 1, indent: 56),
          SwitchListTile(
            secondary: biometricInProgress
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: context.colors.brand,
                    ),
                  )
                : const Icon(Icons.fingerprint),
            title: const Text(
              'Биометрия',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              hasBiometric ? '✓ Подключена' : 'Не подключена',
              style: TextStyle(
                fontSize: 13,
                color: hasBiometric
                    ? context.colors.success
                    : context.colors.textMuted,
              ),
            ),
            value: hasBiometric,
            onChanged: biometricInProgress ? null : onBiometricChanged,
            activeThumbColor: context.colors.brand,
          ),
        ],
      ),
    );
  }
}
