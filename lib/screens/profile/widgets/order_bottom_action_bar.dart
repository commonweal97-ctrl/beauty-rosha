import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_gradient_button.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_price_text.dart';
import 'package:material_ui/material_ui.dart';

/// Нижняя панель действий заказа (оплата и отслеживание).
class OrderBottomActionBar extends StatelessWidget {
  /// Создаёт нижнюю панель действий.
  const OrderBottomActionBar({
    required this.canPay,
    required this.showTracking,
    required this.paymentMethod,
    required this.total,
    required this.bottomPadding,
    required this.onPay,
    required this.onTrack,
    super.key,
  });

  /// Можно ли оплатить заказ.
  final bool canPay;

  /// Показывать ли отслеживание.
  final bool showTracking;

  /// Способ оплаты.
  final String paymentMethod;

  /// Сумма к оплате.
  final double total;

  /// Нижний отступ (safe area).
  final double bottomPadding;

  /// Переход к оплате.
  final VoidCallback onPay;

  /// Открывает отслеживание.
  final VoidCallback onTrack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        bottomPadding > 0 ? bottomPadding + 8 : 16,
      ),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canPay)
            if (paymentMethod == 'invoice')
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.colors.warningBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: context.colors.warningText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Ожидайте, с вами свяжутся для оплаты',
                        style: TextStyle(
                          fontSize: 14,
                          color: context.colors.warningText,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              OrderGradientButton(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [context.colors.brand, context.colors.brandDark],
                ),
                shadowColor: context.colors.brand,
                onTap: onPay,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Оплатить ',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    OrderPriceText(
                      price: total,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
          if (canPay && showTracking) const SizedBox(height: 8),
          if (showTracking)
            OrderGradientButton(
              text: 'Отследить',
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF97316), Color(0xFFEA580C)],
              ),
              shadowColor: const Color(0xFFF97316),
              onTap: onTrack,
              icon: Icons.search,
            ),
        ],
      ),
    );
  }
}
