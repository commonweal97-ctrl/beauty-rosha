import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet выбора валюты.
///
/// Возвращает код валюты (`RUB`/`BYN`/`KZT`) или `null` при закрытии.
Future<String?> showCurrencyPicker(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    useRootNavigator: true,
    builder: (ctx) => Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.colors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Выберите валюту',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          _CurrencyOption(
            currency: 'RUB',
            symbol: '₽',
            label: 'Российский рубль',
            isSelected: true,
            onTap: () => Navigator.pop(ctx, 'RUB'),
          ),
          _CurrencyOption(
            currency: 'BYN',
            symbol: '\u{E901}',
            label: 'Белорусский рубль',
            isSelected: false,
            useCustomFont: true,
            onTap: () => Navigator.pop(ctx, 'BYN'),
          ),
          _CurrencyOption(
            currency: 'KZT',
            symbol: '₸',
            label: 'Казахстанский тенге',
            isSelected: false,
            onTap: () => Navigator.pop(ctx, 'KZT'),
          ),
          const SizedBox(height: 20),
        ],
      ),
    ),
  );
}

class _CurrencyOption extends StatelessWidget {
  const _CurrencyOption({
    required this.currency,
    required this.symbol,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.useCustomFont = false,
  });
  final String currency;
  final String symbol;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool useCustomFont;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isSelected
            ? context.colors.brandLight
            : context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: isSelected
            ? Border.all(color: context.colors.brand.withValues(alpha: 0.3))
            : null,
      ),
      child: Row(
        children: [
          Text(
            symbol,
            style: TextStyle(
              fontSize: useCustomFont ? 22 : 20,
              fontWeight: FontWeight.w700,
              fontFamily: useCustomFont ? 'NBRB' : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
          if (isSelected)
            Icon(Icons.check_circle, color: context.colors.brand, size: 22)
          else
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.colors.textDisabled,
                  width: 2,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
