// lib/screens/profile/assistant_chat/chat_disclaimer.dart
// Дисклеймер (с сервера, мелкий).
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Дисклеймер «Кошечка Аля AI — …».
class ChatDisclaimer extends StatelessWidget {
  /// Создаёт [ChatDisclaimer].
  const ChatDisclaimer({required this.text, super.key});

  /// Текст (с сервера).
  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 10, color: context.colors.textMuted),
      ),
    );
  }
}
