// lib/widgets/pickup/pickup_point_popup.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/pickup_format.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:beauty_rosha/models/pickup_provider_meta.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Popup выбранного ПВЗ (1:1 из pickup_map_screen._buildPointPopup).
class PickupPointPopup extends StatelessWidget {
  /// Создаёт popup.
  const PickupPointPopup({
    required this.point,
    required this.meta,
    required this.onConfirm,
    required this.onClose,
    super.key,
  });

  /// Выбранная точка.
  final PickupPoint point;

  /// Метаданные провайдера.
  final ProviderMeta meta;

  /// Подтвердить выбор.
  final VoidCallback onConfirm;

  /// Закрыть popup.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: meta.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: meta.logoAsset.isNotEmpty
                            ? Image.asset(
                                meta.logoAsset,
                                width: 32,
                                height: 32,
                                errorBuilder: (_, _, _) => Text(
                                  meta.name[0],
                                  style: TextStyle(
                                    color: meta.color,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 20,
                                  ),
                                ),
                              )
                            : Text(
                                meta.name[0],
                                style: TextStyle(
                                  color: meta.color,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 20,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            point.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            point.address,
                            style: TextStyle(
                              fontSize: 14,
                              color: context.colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: onClose,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: context.colors.surfaceAlt,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.close,
                          size: 18,
                          color: context.colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      _infoRow(
                        context,
                        Icons.access_time,
                        'Срок доставки',
                        Text(
                          formatDeliveryDays(point.deliveryDays),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: context.colors.brand,
                          ),
                        ),
                        valueColor: context.colors.brand,
                      ),
                      const SizedBox(height: 8),
                      _infoRow(
                        context,
                        Icons.local_shipping,
                        'Стоимость',
                        point.isFree
                            ? const Text('Бесплатно')
                            : context.formatPrice(point.deliveryCost),
                        valueColor: point.isFree
                            ? context.colors.success
                            : context.colors.textPrimary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.colors.brand,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Выбрать этот пункт',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(
    BuildContext context,
    IconData icon,
    String label,
    Widget value, {
    Color? valueColor,
  }) {
    final currency = context.read<CurrencyProvider>();
    return Row(
      children: [
        Icon(icon, size: 16, color: context.colors.textMuted),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(fontSize: 13, color: context.colors.textMuted),
        ),
        const Spacer(),
        DefaultTextStyle.merge(
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: currency.fontFamily,
            color: valueColor ?? context.colors.textPrimary,
          ),
          child: value,
        ),
      ],
    );
  }
}
