import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/date_format.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/profile/widgets/expiration_date_text.dart';
import 'package:beauty_rosha/screens/profile/widgets/pickup_code_text.dart';
import 'package:material_ui/material_ui.dart';

/// Блок «Пункт выдачи» (ПВЗ: провайдер, адрес, код, срок хранения).
class OrderPickupInfo extends StatelessWidget {
  /// Создаёт [OrderPickupInfo].
  const OrderPickupInfo({required this.order, required this.data, super.key});

  /// Заказ (expiration_date, pickup_code, status, ...).
  final Map<String, dynamic> order;

  /// delivery_data (provider, point_name, point_address).
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final pointName = data['point_name'] ?? '';
    final pointAddress = data['point_address'] ?? '';
    final provider = data['provider'] ?? '';

    final fivepostExpiration = order['fivepost_expiration_date'];
    final cdekExpiration = order['cdek_storage_expiration_date'];
    final yandexExpiration = order['yandex_storage_expiration_date'];
    final ozonExpiration = order['ozon_storage_expiration_date'];
    final expirationDate =
        cdekExpiration ??
        yandexExpiration ??
        fivepostExpiration ??
        ozonExpiration;

    final yandexPickupCode = order['yandex_pickup_code'];
    final fivepostSecurityCode = order['fivepost_security_code'];
    final cdekDeliveryPoint = order['cdek_delivery_point'];

    final providerIcons = {
      'cdek': 'assets/images/CDEKLogo.png',
      'yandex': 'assets/images/YandexLogo.png',
      'fivepost': 'assets/images/5postlogo.png',
      'russian_post': 'assets/images/Pochalogo.png',
      'ozon': 'assets/images/OzonLogo.png',
    };
    final iconPath = providerIcons[provider];

    return Container(
      width: double.infinity,
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Пункт выдачи',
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
              if (iconPath != null)
                Container(
                  width: 44,
                  height: 44,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      iconPath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Center(
                        child: Text(
                          provider.toString().toUpperCase().length >= 2
                              ? provider.toString().toUpperCase().substring(
                                  0,
                                  2,
                                )
                              : '?',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (asString(pointName)?.isNotEmpty ?? false)
                          ? asString(pointName)!
                          : 'ПВЗ',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (asString(pointAddress)?.isNotEmpty ?? false) ...[
                      const SizedBox(height: 4),
                      Text(
                        asString(pointAddress) ?? '',
                        style: TextStyle(
                          fontSize: 14,
                          color: context.colors.textMuted,
                        ),
                      ),
                    ],
                    if ((cdekDeliveryPoint != null &&
                            cdekDeliveryPoint.toString().isNotEmpty) ||
                        (yandexPickupCode != null &&
                            yandexPickupCode.toString().isNotEmpty) ||
                        (fivepostSecurityCode != null &&
                            fivepostSecurityCode.toString().isNotEmpty)) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.brandLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.qr_code,
                              size: 14,
                              color: context.colors.brand,
                            ),
                            const SizedBox(width: 6),
                            PickupCodeText(
                              code:
                                  (cdekDeliveryPoint ??
                                          yandexPickupCode ??
                                          fivepostSecurityCode)
                                      as String?,
                              color: context.colors.brand,
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (expirationDate != null &&
                        expirationDate.toString().isNotEmpty &&
                        order['status'] == 'ready_pickup') ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.warningBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 14,
                              color: context.colors.warningText,
                            ),
                            const SizedBox(width: 6),
                            ExpirationDateText(
                              formattedDate: formatDateLong(
                                expirationDate.toString(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
