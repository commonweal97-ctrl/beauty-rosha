import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/profile/widgets/address_details_text.dart';
import 'package:beauty_rosha/screens/profile/widgets/delivery_date_text.dart';
import 'package:material_ui/material_ui.dart';

/// Блок «Курьерская доставка» (адрес, дата/время).
class OrderCourierInfo extends StatelessWidget {
  /// Создаёт [OrderCourierInfo].
  const OrderCourierInfo({required this.data, super.key});

  /// delivery_data заказа (address, apartment, floor, ...).
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final address = data['address'] ?? '';
    final apartment = data['apartment'] ?? '';
    final floor = data['floor'] ?? '';
    final entrance = data['entrance'] ?? '';
    final doorphone = data['doorphone'] ?? '';
    final deliveryDate = data['delivery_date'] ?? '';
    final deliveryTime = data['delivery_time'] ?? '';

    return Container(
      width: double.infinity,
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Курьерская доставка',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 18,
                color: context.colors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (asString(address)?.isNotEmpty ?? false)
                          ? asString(address)!
                          : 'Адрес не указан',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if ((asString(apartment)?.isNotEmpty ?? false) ||
                        (asString(floor)?.isNotEmpty ?? false) ||
                        (asString(entrance)?.isNotEmpty ?? false))
                      AddressDetailsText(
                        apartment: apartment,
                        floor: floor,
                        entrance: entrance,
                        doorphone: doorphone,
                        color: context.colors.textMuted,
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (asString(deliveryDate)?.isNotEmpty ?? false) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 18,
                    color: context.colors.brand,
                  ),
                  const SizedBox(width: 8),
                  DeliveryDateText(
                    deliveryDate: deliveryDate,
                    deliveryTime: deliveryTime,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
