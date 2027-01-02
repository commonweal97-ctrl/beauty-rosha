// lib/screens/profile/assistant_chat/message_bubble.dart
// Пузырь сообщения (SSOT-цвета AppColors).
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/assistant_message.dart';
import 'package:beauty_rosha/screens/catalog/search_screen.dart';
import 'package:beauty_rosha/screens/profile/assistant_chat/product_row.dart';
import 'package:material_ui/material_ui.dart';

/// Пузырь сообщения ассистента/пользователя.
class MessageBubble extends StatelessWidget {
  /// Создаёт [MessageBubble].
  const MessageBubble({required this.message, super.key});

  /// Сообщение.
  final AssistantMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        decoration: BoxDecoration(
          color: isUser ? colors.brand : colors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(isUser ? 14 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 14),
          ),
          border: isUser ? null : Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                color: isUser ? colors.onBrand : colors.textPrimary,
                fontSize: 14,
              ),
            ),
            for (final p in message.products) ProductRow(product: p),
            if (!isUser && (message.searchUrl ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: GestureDetector(
                  onTap: () {
                    final q =
                        Uri.tryParse(
                          message.searchUrl!,
                        )?.queryParameters['q'] ??
                        '';
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SearchScreen(initialQuery: q),
                      ),
                    );
                  },
                  child: Text(
                    'Посмотрите все →',
                    style: TextStyle(
                      color: colors.brand,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
