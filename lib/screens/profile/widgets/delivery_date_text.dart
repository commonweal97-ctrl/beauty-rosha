// lib/screens/profile/widgets/delivery_date_text.dart
import 'package:beauty_rosha/core/date_format.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:material_ui/material_ui.dart';

/// Текст даты доставки (дата + интервал).
class DeliveryDateText extends StatelessWidget {
  /// Создаёт текст.
  const DeliveryDateText({
    required this.deliveryDate,
    required this.deliveryTime,
    super.key,
  });

  /// Дата доставки.
  final dynamic deliveryDate;

  /// Время/интервал.
  final dynamic deliveryTime;

  @override
  Widget build(BuildContext context) {
    final formattedDate = formatDateShort(asString(deliveryDate) ?? '');
    final timeStr = (asString(deliveryTime)?.isNotEmpty ?? false)
        ? ' с ${asString(deliveryTime)!.replaceAll('-', ' до ')}'
        : '';
    return Text(
      'Доставим $formattedDate$timeStr',
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    );
  }
}
