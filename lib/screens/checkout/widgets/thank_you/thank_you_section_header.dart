import 'package:material_ui/material_ui.dart';

/// Заголовок секции на экране «Спасибо за заказ».
class ThankYouSectionHeader extends StatelessWidget {
  /// Создаёт заголовок.
  const ThankYouSectionHeader({required this.title, super.key});

  /// Текст заголовка.
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
    );
  }
}
