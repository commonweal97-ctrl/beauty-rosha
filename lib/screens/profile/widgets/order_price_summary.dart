// lib/screens/profile/widgets/order_price_summary.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/payment_method_meta.dart';
import 'package:beauty_rosha/core/plural.dart';
import 'package:beauty_rosha/models/order_detail_view.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_payment_method_chip.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_price_text.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_status_pill.dart';
import 'package:material_ui/material_ui.dart';

/// Сводка по заказу: количество, скидки, доставка, итог, статус, метод оплаты.
class OrderPriceSummary extends StatelessWidget {
  /// Создаёт сводку.
  const OrderPriceSummary({
    required this.itemCount,
    required this.view,
    super.key,
  });

  /// Количество позиций (считается в State по _items).
  final int itemCount;

  /// Доменная view заказа (C-3).
  final OrderDetailView view;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatItemsCount(itemCount),
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.textPrimary,
                ),
              ),
              OrderPriceText(price: view.subtotal),
            ],
          ),
          if (view.saleDiscount > 0) ...[
            const SizedBox(height: 4),
            _DiscountRow(label: 'Скидка по акции', amount: view.saleDiscount),
          ],
          if (view.promoDiscount > 0) ...[
            const SizedBox(height: 4),
            _DiscountRow(label: 'Промо-акция', amount: view.promoDiscount),
          ],
          if (view.loyaltyDiscount > 0) ...[
            const SizedBox(height: 4),
            _DiscountRow(
              label: 'Скидка по Б-карте',
              amount: view.loyaltyDiscount,
            ),
          ],
          if (view.firstOrderDiscount > 0) ...[
            const SizedBox(height: 4),
            _DiscountRow(label: 'Иные скидки', amount: view.firstOrderDiscount),
          ],
          if (view.bonusDiscount > 0) ...[
            const SizedBox(height: 4),
            _DiscountRow(label: 'Списано бонусов', amount: view.bonusDiscount),
          ],
          if (view.deliveryCost > 0) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Доставка',
                  style: TextStyle(
                    fontSize: 14,
                    color: context.colors.textPrimary,
                  ),
                ),
                OrderPriceText(
                  price: view.deliveryCost,
                  fontWeight: FontWeight.w500,
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Итого',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              OrderPriceText(
                price: view.total,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: context.colors.brand,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OrderStatusPill(
                text:
                    view.statusText ?? (view.isPaid ? 'Оплачен' : 'Не оплачен'),
                color: view.statusColor,
                statusClass: view.statusClass,
                isPaid: view.isPaid,
              ),
              const SizedBox(width: 10),
              OrderPaymentMethodChip(
                text: PaymentMethodMeta.labelOf(view.paymentMethod),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Строка скидки (label + сумма со знаком минус).
class _DiscountRow extends StatelessWidget {
  const _DiscountRow({required this.label, required this.amount});

  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: context.colors.success),
        ),
        OrderPriceText(
          price: amount,
          color: context.colors.success,
          prefix: '−',
        ),
      ],
    );
  }
}
