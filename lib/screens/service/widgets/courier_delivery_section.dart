import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/service/widgets/info_card.dart';
import 'package:material_ui/material_ui.dart';

/// Секция «Курьерская доставка по Брянску» (2 InfoCard + комбинированный блок).
class CourierDeliverySection extends StatelessWidget {
  /// Создаёт секцию.
  const CourierDeliverySection({
    required this.pickupPrice,
    required this.pickupNote,
    required this.deliveryPrice,
    required this.deliveryNote,
    required this.combinedPrice,
    required this.combinedNote,
    super.key,
  });

  /// Цена забора.
  final String pickupPrice;

  /// Примечание к забору.
  final String pickupNote;

  /// Цена доставки.
  final String deliveryPrice;

  /// Примечание к доставке.
  final String deliveryNote;

  /// Цена «забор + доставка».
  final String combinedPrice;

  /// Примечание к «забор + доставка».
  final String combinedNote;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Курьерская доставка по Брянску',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: InfoCard(
                title: 'Забор инструмента',
                subtitle: 'Курьер заберёт по вашему адресу.',
                price: pickupPrice,
                note: pickupNote,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: InfoCard(
                title: 'Доставка готового',
                subtitle: 'Курьер привезёт обратно.',
                price: deliveryPrice,
                note: deliveryNote,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.colors.border),
          ),
          child: Text(
            'Забор + доставка: $combinedPrice\n$combinedNote',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
          ),
        ),
      ],
    );
  }
}
