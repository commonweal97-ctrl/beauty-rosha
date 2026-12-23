// lib/screens/profile/widgets/address_details_text.dart
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:material_ui/material_ui.dart';

/// Детали адреса: квартира, этаж, подъезд, домофон.
class AddressDetailsText extends StatelessWidget {
  /// Создаёт текст деталей.
  const AddressDetailsText({
    required this.apartment,
    required this.floor,
    required this.entrance,
    required this.doorphone,
    required this.color,
    super.key,
  });

  /// Квартира.
  final dynamic apartment;

  /// Этаж.
  final dynamic floor;

  /// Подъезд.
  final dynamic entrance;

  /// Домофон.
  final dynamic doorphone;

  /// Цвет текста.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final floorStr = (asString(floor)?.isNotEmpty ?? false)
        ? ', этаж: $floor'
        : '';
    final entranceStr = (asString(entrance)?.isNotEmpty ?? false)
        ? ', подъезд: $entrance'
        : '';
    final doorphoneStr = (asString(doorphone)?.isNotEmpty ?? false)
        ? ', домофон: $doorphone'
        : '';
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        'Кв: $apartment$floorStr$entranceStr$doorphoneStr',
        style: TextStyle(fontSize: 13, color: color),
      ),
    );
  }
}
