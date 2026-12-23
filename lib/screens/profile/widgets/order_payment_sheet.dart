import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/payment_method_meta.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_payment_option.dart';
import 'package:material_ui/material_ui.dart';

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
    this.limits,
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

  /// SSOT: лимиты способов оплаты (PaymentService::limits).
  final Map<String, dynamic>? limits;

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
              iconPath: PaymentMethodMeta.of('card')!.icon,
              title: PaymentMethodMeta.of('card')!.label,
              subtitle: PaymentMethodMeta.of('card')!.description,
              onTap: onCard,
            ),
            if (isAwaitingPayment &&
                deliveryCost == 0 &&
                (deliveryMethod == 'pickup-store' ||
                    deliveryMethod == 'courier'))
              OrderPaymentOption(
                iconPath: PaymentMethodMeta.of('cod')!.icon,
                title: PaymentMethodMeta.of('cod')!.label,
                subtitle: PaymentMethodMeta.of('cod')!.description,
                onTap: onCod,
              ),
            // SSOT: лимиты с сервера (PaymentService::limits),
            // fallback не используется.
            if ((limits?['podeli_max'] as num?) != null &&
                total <= (limits!['podeli_max'] as num)) ...[
              OrderPaymentOption(
                iconPath: PaymentMethodMeta.of('podeli')!.icon,
                title: PaymentMethodMeta.of('podeli')!.label,
                subtitle: PaymentMethodMeta.of('podeli')!.description,
                onTap: onPodeli,
              ),
              const SizedBox(height: 12),
            ],
            if ((limits?['split_max'] as num?) != null &&
                total <= (limits!['split_max'] as num))
              OrderPaymentOption(
                iconPath: PaymentMethodMeta.of('yandex_split')!.icon,
                title: PaymentMethodMeta.of('yandex_split')!.label,
                subtitle: PaymentMethodMeta.of('yandex_split')!.description,
                onTap: onSplit,
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
