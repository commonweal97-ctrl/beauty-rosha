// lib/screens/profile/assistant_chat/chat_input.dart
// Поле ввода + кнопка отправки (hint — с сервера).
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Поле ввода сообщения.
class ChatInput extends StatelessWidget {
  /// Создаёт [ChatInput].
  const ChatInput({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.sending,
    required this.onSend,
    super.key,
  });

  /// Контроллер текста.
  final TextEditingController controller;

  /// Фокус.
  final FocusNode focusNode;

  /// Подсказка (с сервера).
  final String hint;

  /// Отправка (блокирует кнопку).
  final bool sending;

  /// Отправить.
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.border),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(color: colors.textMuted, fontSize: 14),
                  filled: true,
                  fillColor: colors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: border,
                  enabledBorder: border,
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: colors.brand),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: sending ? null : onSend,
              icon: const Icon(Icons.send),
              color: colors.brand,
            ),
          ],
        ),
      ),
    );
  }
}
