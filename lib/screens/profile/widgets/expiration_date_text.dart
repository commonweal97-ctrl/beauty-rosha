// lib/screens/profile/widgets/expiration_date_text.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Текст срока хранения заказа.
class ExpirationDateText extends StatelessWidget {
  /// Создаёт текст.
  const ExpirationDateText({required this.formattedDate, super.key});

  /// Отформатированная дата.
  final String formattedDate;

  @override
  Widget build(BuildContext context) {
    return Text(
      'Срок хранения до: $formattedDate',
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: context.colors.warningText,
      ),
    );
  }
}
