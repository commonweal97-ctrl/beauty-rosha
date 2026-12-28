import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Содержимое попапа Б·Карты (QR-код, бонусы или активация).
class QrPopupContent extends StatelessWidget {
  /// Создаёт содержимое попапа.
  const QrPopupContent({
    required this.cardData,
    required this.bonusBalance,
    required this.onActivateCard,
    super.key,
    this.error,
  });

  /// Данные карты.
  final Map<String, dynamic>? cardData;

  /// Бонусный баланс.
  final int bonusBalance;

  /// Текст ошибки (если есть).
  final String? error;

  /// Запускает активацию карты.
  final VoidCallback onActivateCard;

  @override
  Widget build(BuildContext context) {
    final isGuest = cardData?['is_guest'] == true;
    final hasCard = cardData?['has_card'] == true;
    final cardNumber = asString(cardData?['card_number']);
    final currency = context.watch<CurrencyProvider>();

    if (error != null) {
      return Center(
        child: Text(
          'Ошибка: $error',
          style: TextStyle(color: context.colors.textMuted),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Center(
          child: Text(
            'Б·Карта',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 24),
        if (isGuest) ...[
          const SizedBox(height: 40),
          Icon(
            Icons.lock_outline,
            size: 64,
            color: context.colors.brand.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          Text(
            'Авторизуйтесь для доступа к Б·Карте',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: context.colors.textSecondary),
          ),
        ] else if (hasCard && cardNumber != null) ...[
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border.all(color: context.colors.border),
                borderRadius: BorderRadius.circular(20),
              ),
              child: QrImageView(
                data: cardNumber,
                size: 220,
                backgroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              cardNumber,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                letterSpacing: 3,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Покажите код на кассе для скидки',
              style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            ),
          ),
          const SizedBox(height: 28),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              color: context.colors.brandLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(
                  'Бонусный баланс',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$bonusBalance',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    color: context.colors.brand,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'бонусов',
                  style: TextStyle(
                    fontSize: 14,
                    color: context.colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 20),
          Icon(
            Icons.credit_card_off,
            size: 64,
            color: context.colors.brand.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          const Text(
            'У вас пока нет Б·Карты',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'Уникальные цены на все товары',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: context.colors.textMuted),
          ),
          const SizedBox(height: 24),
          Builder(
            builder: (context) {
              final cond1 =
                  'Соберите заказ от ${currency.formatConverted(5000)} '
                  '${currency.symbol} — карта активируется автоматически';
              final cond2 =
                  'Или активируйте мгновенно за '
                  '${currency.formatConverted(499)} ${currency.symbol}';
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.colors.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _buildConditionRow(context, '1', cond1, currency),
                    const SizedBox(height: 12),
                    _buildConditionRow(context, '2', cond2, currency),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onActivateCard,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.brand,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Активировать за ${currency.formatConverted(499)} ',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(
                      text: currency.symbol,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        fontFamily: currency.fontFamily,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              '*за исключением товаров, на которые уже снижена цена по акции',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: context.colors.textDisabled,
              ),
            ),
          ),
        ],
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildConditionRow(
    BuildContext context,
    String number,
    String text,
    CurrencyProvider currency,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: context.colors.brand.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
                color: context.colors.brand,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 13,
                color: context.colors.textSecondary,
                height: 1.4,
              ),
              children: _parseConditionText(text, currency),
            ),
          ),
        ),
      ],
    );
  }

  List<TextSpan> _parseConditionText(String text, CurrencyProvider currency) {
    final spans = <TextSpan>[];
    final parts = text.split(currency.symbol);

    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        spans.add(TextSpan(text: parts[i]));
      }
      if (i < parts.length - 1) {
        spans.add(
          TextSpan(
            text: currency.symbol,
            style: TextStyle(fontFamily: currency.fontFamily),
          ),
        );
      }
    }

    return spans;
  }
}
