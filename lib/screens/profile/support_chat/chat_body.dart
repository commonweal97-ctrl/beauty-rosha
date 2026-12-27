import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/support_message.dart';
import 'package:beauty_rosha/screens/profile/support_chat/date_divider.dart';
import 'package:beauty_rosha/screens/profile/support_chat/message_bubble.dart';
import 'package:material_ui/material_ui.dart';

/// Тело чата: загрузка / пусто / список сообщений с разделителями дат.
class ChatBody extends StatelessWidget {
  /// Создаёт тело.
  const ChatBody({
    required this.messages,
    required this.isLoading,
    required this.formatTime,
    required this.shouldShowDate,
    required this.onRetry,
    required this.scrollController,
    super.key,
  });

  /// Сообщения.
  final List<SupportMessage> messages;

  /// Идёт загрузка.
  final bool isLoading;

  /// Формат времени.
  final String Function(String) formatTime;

  /// Показывать ли разделитель даты перед сообщением index.
  final bool Function(int) shouldShowDate;

  /// Колбэк повтора отправки.
  final void Function(SupportMessage) onRetry;

  /// Контроллер прокрутки.
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(color: context.colors.brand),
      );
    }

    if (messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                Icons.chat_bubble_outline,
                size: 40,
                color: context.colors.brand,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Нет сообщений',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: context.colors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Напишите первое сообщение',
              style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      key: const ValueKey('chat_list'),
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      itemCount: messages.length,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemBuilder: (context, index) {
        final msg = messages[index];
        final showDate = shouldShowDate(index);
        return Column(
          key: ValueKey('msg_${msg.id}_${msg.tempId ?? index}'),
          children: [
            if (showDate) DateDivider(date: msg.createdAt),
            MessageBubble(
              message: msg,
              formatTime: formatTime,
              onRetry: msg.isFailed ? () => onRetry(msg) : null,
            ),
          ],
        );
      },
    );
  }
}
