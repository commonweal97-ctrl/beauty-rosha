// lib/screens/profile/widgets/pickup_code_text.dart
import 'package:material_ui/material_ui.dart';

/// Текст кода выдачи (CDEK/Яндекс/FivePost).
class PickupCodeText extends StatelessWidget {
  /// Создаёт текст.
  const PickupCodeText({required this.code, required this.color, super.key});

  /// Код выдачи (первый не-null).
  final String? code;

  /// Цвет.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      'Код выдачи: ${code ?? ''}',
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
    );
  }
}
