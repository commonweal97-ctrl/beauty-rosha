import 'package:beauty_rosha/core/date_format.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_courier_info.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_pickup_info.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_store_info.dart';
import 'package:beauty_rosha/widgets/order/delivery_progress_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Блок информации о доставке заказа (склад, курьер, ПВЗ).
class OrderDeliverySection extends StatelessWidget {
  /// Создаёт блок доставки.
  const OrderDeliverySection({
    required this.order,
    required this.deliveryData,
    required this.deliveryMethod,
    required this.orderStatus,
    required this.showDeliveryProgress,
    required this.onCallPhone,
    super.key,
  });

  /// Данные заказа.
  final Map<String, dynamic> order;

  /// Распарсенные данные доставки.
  final Map<String, dynamic> deliveryData;

  /// Способ доставки.
  final String deliveryMethod;

  /// Статус заказа.
  final String orderStatus;

  /// Показывать ли прогресс доставки.
  final bool showDeliveryProgress;

  /// Позвонить по телефону.
  final void Function(String) onCallPhone;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (deliveryMethod == 'pickup-store') ...[
          OrderStoreInfo(store: deliveryData, onCallPhone: onCallPhone),
          if (showDeliveryProgress) ...[
            const SizedBox(height: 12),
            DeliveryProgressBar(
              status: orderStatus,
              deliveryMethod: deliveryMethod,
              createdAt: formatDateLong(asString(order['created_at']) ?? ''),
              completedAt: asString(order['paid_at']),
            ),
          ],
        ],
        if (deliveryMethod == 'courier') ...[
          OrderCourierInfo(data: deliveryData),
          if (showDeliveryProgress) ...[
            const SizedBox(height: 12),
            DeliveryProgressBar(
              status: orderStatus,
              deliveryMethod: deliveryMethod,
              createdAt: formatDateLong(asString(order['created_at']) ?? ''),
              completedAt: asString(order['paid_at']),
            ),
          ],
        ],
        if (deliveryMethod == 'pickup-point') ...[
          OrderPickupInfo(order: order, data: deliveryData),
          if (showDeliveryProgress) ...[
            const SizedBox(height: 12),
            DeliveryProgressBar(
              status: orderStatus,
              deliveryMethod: deliveryMethod,
              createdAt: formatDateLong(asString(order['created_at']) ?? ''),
              shippingAt:
                  asString(order['cdek_exported_at']) ??
                  asString(order['yandex_exported_at']) ??
                  asString(order['fivepost_exported_at']) ??
                  asString(order['russianpost_exported_at']),
              completedAt: asString(order['paid_at']),
              estimatedDeliveryDate: asString(order['estimated_delivery_date']),
            ),
          ],
        ],
      ],
    );
  }
}
