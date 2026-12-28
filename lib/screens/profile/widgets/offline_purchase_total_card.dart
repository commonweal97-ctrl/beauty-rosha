import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/plural.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:material_ui/material_ui.dart';

/// Карточка итогов в деталях офлайн-покупки.
class OfflinePurchaseTotalCard extends StatelessWidget {
  /// Создаёт карточку итогов.
  const OfflinePurchaseTotalCard({
    required this.total,
    required this.itemCount,
    required this.paymentMethod,
    super.key,
  });

  /// Итоговая сумма.
  final double total;

  /// Количество товаров.
  final int itemCount;

  /// Способ оплаты.
  final String paymentMethod;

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
                '$itemCount ${itemsWord(itemCount)}',
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.textPrimary,
                ),
              ),
              context.formatPrice(total, color: context.colors.textPrimary),
            ],
          ),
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
              context.formatPrice(
                total,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: context.colors.brand,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: context.colors.successBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                paymentMethod,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.colors.successText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
