import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_payment_option.dart';
import 'package:flutter/material.dart';

/// Bottom-sheet выбора способа оплаты заказа.
class OrderPaymentSheet extends StatelessWidget {
  /// Создаёт sheet.
  const OrderPaymentSheet({
    required this.total,
    required this.isAwaitingPayment,
    required this.deliveryCost,
    required this.deliveryMethod,
    required this.onCard,
    required this.onCod,
    required this.onPodeli,
    required this.onSplit,
    super.key,
  });

  /// Сумма заказа (RUB).
  final double total;

  /// Заказ ожидает оплаты.
  final bool isAwaitingPayment;

  /// Стоимость доставки.
  final double deliveryCost;

  /// Способ доставки.
  final String deliveryMethod;

  /// Оплата картой онлайн.
  final VoidCallback onCard;

  /// Оплата при получении.
  final VoidCallback onCod;

  /// Подели.
  final VoidCallback onPodeli;

  /// Яндекс Сплит.
  final VoidCallback onSplit;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Выберите способ оплаты',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            OrderPaymentOption(
              iconPath: 'assets/payment/card-credit-finance.svg',
              title: 'Картой онлайн',
              subtitle: 'Банковской картой',
              onTap: onCard,
            ),
            if (isAwaitingPayment &&
                deliveryCost == 0 &&
                (deliveryMethod == 'pickup-store' ||
                    deliveryMethod == 'courier'))
              OrderPaymentOption(
                iconPath: 'assets/payment/hand-money-cash-hold-coins.svg',
                title: 'При получении',
                subtitle: 'Оплата при получении заказа',
                onTap: onCod,
              ),
            if (total <= 30000)
              OrderPaymentOption(
                iconPath: 'assets/payment/logo_podeli.png',
                title: 'Подели',
                subtitle: 'Оплата частями без переплат',
                onTap: onPodeli,
              ),
            const SizedBox(height: 12),
            if (total <= 50000)
              OrderPaymentOption(
                iconPath: 'assets/payment/ya_split.png',
                title: 'Сплит',
                subtitle: 'Оплата частями от Яндекса',
                onTap: onSplit,
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
