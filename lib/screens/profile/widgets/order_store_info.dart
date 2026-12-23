import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_info_row.dart';
import 'package:material_ui/material_ui.dart';

/// Блок «Самовывоз из магазина» (адрес, график, телефон) — данные с сервера.
class OrderStoreInfo extends StatelessWidget {
  /// Создаёт [OrderStoreInfo].
  const OrderStoreInfo({required this.onCallPhone, this.store, super.key});

  /// Колбэк «позвонить» (номер магазина).
  final void Function(String) onCallPhone;

  /// Данные магазина из delivery_data (name/store_name, address, phone, work_hours).
  final Map<String, dynamic>? store;

  @override
  Widget build(BuildContext context) {
    final data = store ?? const <String, dynamic>{};
    final name = (asString(data['name'])?.isNotEmpty ?? false)
        ? asString(data['name'])!
        : (asString(data['store_name']) ?? '');
    final address = asString(data['address']) ?? '';
    final phone = asString(data['phone']) ?? '';
    final workHours = asString(data['work_hours']) ?? '';

    return Container(
      width: double.infinity,
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Самовывоз из магазина',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          if (name.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
          if (address.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              address,
              style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            ),
          ],
          if (workHours.isNotEmpty || phone.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  if (workHours.isNotEmpty)
                    OrderInfoRow(label: 'График', value: workHours),
                  if (workHours.isNotEmpty && phone.isNotEmpty)
                    const SizedBox(height: 10),
                  if (phone.isNotEmpty)
                    GestureDetector(
                      onTap: () => onCallPhone(phone),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Телефон',
                            style: TextStyle(
                              fontSize: 14,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(
                                Icons.phone_outlined,
                                size: 16,
                                color: context.colors.brand,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                phone,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.colors.brand,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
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
