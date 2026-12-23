// lib/widgets/cart/first_order_discount_banner.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Баннер скидки на первый заказ в приложении.
///
/// Архитектура:
/// - Слушает CartProvider через Consumer и автоматически обновляется
///   при изменении корзины.
/// - Использует единый PriceFormatter (context.formatPrice)
///   и CurrencyProvider для конвертации.
class FirstOrderDiscountBanner extends StatelessWidget {
  /// Баннер скидки первого заказа (деньги).
  const FirstOrderDiscountBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        if (cart.firstOrderDiscount <= 0 || cart.firstOrderInfo == null) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.colors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/images/mobile-b-roscha.webp',
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: context.colors.success.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.phone_android,
                        color: context.colors.success,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Ваша скидка на первый заказ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Не упустите возможность - добавьте товары! '
                        'Она действует лишь раз.',
                        style: TextStyle(
                          fontSize: 11,
                          color: context.colors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _showDetails(context),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.colors.surfaceAlt,
                          ),
                          child: Icon(
                            Icons.info_outline,
                            size: 12,
                            color: context.colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        context.formatPrice(
                          cart.firstOrderDiscount,
                          fontWeight: FontWeight.w700,
                          color: context.colors.success,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDetails(BuildContext context) {
    final currency = context.read<CurrencyProvider>();
    final cart = context.read<CartProvider>();
    final maxDiscountRub =
        (cart.firstOrderInfo?['max_discount'] as num?)?.toDouble() ?? 0.0;
    final formattedMax = currency.formatConverted(maxDiscountRub);
    final maxDiscountText = '$formattedMax ${currency.symbol}';

    showDialog<void>(
      context: context,
      builder: (ctx) => Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Ваша скидка на первый заказ',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Скидка равна 5% от суммы корзины и не может превышать '
                '$maxDiscountText. Скидка суммируется с другими акциями '
                'и предложениями.',
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(
                    backgroundColor: context.colors.surfaceAlt,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    'Понятно',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.colors.brand,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierColor: Colors.black54,
    );
  }
}
