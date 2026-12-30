import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/support_message.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/support_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Логика отправки и повторной отправки сообщений в чате поддержки.
mixin SupportChatSendMixin<T extends StatefulWidget> on State<T> {
  /// Тег логгера.
  String get chatLogTag;

  /// ID тикета.
  int get chatTicketId;

  /// Контроллер поля ввода.
  TextEditingController get chatMessageController;

  /// Фокус поля ввода.
  FocusNode get chatFocusNode;

  /// Сообщения чата.
  List<SupportMessage> get chatMessages;

  /// Текущий статус тикета.
  String get chatStatus;

  /// Обновляет текущий статус тикета.
  set chatStatus(String value);

  /// Сбрасывает кэш отображения дат.
  void clearChatDateCache();

  /// Прокручивает чат вниз.
  void scrollChatToBottom();

  /// Показывает снекбар ошибки с необязательным действием.
  void showChatErrorSnackBar(
    String text, {
    String? actionLabel,
    VoidCallback? onAction,
  });

  /// Отправляет текст сообщения.
  Future<void> sendChatMessage() async {
    final text = chatMessageController.text.trim();
    if (text.isEmpty) return;

    unawaited(HapticFeedback.lightImpact());

    final localMsg = SupportMessage(
      id: 0,
      userId: 1,
      message: text,
      createdAt: DateTime.now().toIso8601String(),
      isMine: true,
      isPending: true,
    );

    setState(() {
      chatMessages.add(localMsg);
      clearChatDateCache();
      chatMessageController.clear();
    });

    scrollChatToBottom();
    chatFocusNode.requestFocus();

    try {
      if (chatStatus == 'closed') {
        final statusResult = await SupportService.toggleStatus(chatTicketId);

        if (!mounted) return;

        if (statusResult.isFailure) {
          AppLogger.warning(
            chatLogTag,
            'toggle-status failed: ${statusResult.errorOrNull?.message}',
          );
          return;
        }
      }

      final result = await ApiService.post('/api/support/send', {
        'ticket_id': chatTicketId,
        'message': text,
      });

      if (!mounted) return;

      if (result.isFailure) {
        AppLogger.warning(
          chatLogTag,
          'send message failed: ${result.errorOrNull?.message}',
        );
        markChatMessageFailed(text);
        return;
      }

      final data = result.valueOrNull?['data'];
      if (data is! Map) {
        markChatMessageFailed(text);
        return;
      }

      chatStatus = (data['status'] as String?) ?? 'open';
      final sentId = (data['id'] as num?)?.toInt() ?? 0;

      setState(() {
        final index = chatMessages.indexWhere(
          (m) => m.id == 0 && m.message == text && m.isPending,
        );

        if (index != -1) {
          chatMessages[index] = SupportMessage(
            id: sentId,
            userId: 1,
            message: text,
            createdAt: chatMessages[index].createdAt,
            isMine: true,
            isSent: true,
          );
        }
        clearChatDateCache();
      });

      if (sentId > 0) {
        updateLastChatMessageId(sentId);
      }
    } on Exception catch (e, st) {
      AppLogger.error(chatLogTag, 'sendMessage unexpected error', e, st);
      markChatMessageFailed(text);
    }
  }

  /// Обновляет ID последнего сообщения после успешной отправки.
  void updateLastChatMessageId(int id);

  /// Помечает сообщение как неотправленное и предлагает повторить.
  void markChatMessageFailed(String text) {
    if (!mounted) return;

    setState(() {
      final index = chatMessages.indexWhere(
        (m) => m.id == 0 && m.message == text && m.isPending,
      );

      if (index != -1) {
        chatMessages[index] = chatMessages[index].copyWith(
          isPending: false,
          isFailed: true,
        );
      }
    });

    showChatErrorSnackBar(
      'Ошибка отправки',
      actionLabel: 'Повторить',
      onAction: () => retryChatMessage(text),
    );
  }

  /// Повторно отправляет неотправленное сообщение.
  Future<void> retryChatMessage(String text) async {
    setState(() {
      final index = chatMessages.indexWhere(
        (m) => m.id == 0 && m.message == text && m.isFailed,
      );
      if (index != -1) {
        chatMessages[index] = chatMessages[index].copyWith(
          isPending: true,
          isFailed: false,
        );
      }
    });

    try {
      final result = await ApiService.post('/api/support/send', {
        'ticket_id': chatTicketId,
        'message': text,
      });

      if (!mounted) return;

      if (result.isFailure) {
        AppLogger.warning(
          chatLogTag,
          'retrySend failed: ${result.errorOrNull?.message}',
        );
        markChatMessageFailed(text);
        return;
      }

      final data = result.valueOrNull?['data'];
      if (data is! Map) {
        markChatMessageFailed(text);
        return;
      }

      final sentId = (data['id'] as num?)?.toInt() ?? 0;

      setState(() {
        final index = chatMessages.indexWhere(
          (m) => m.id == 0 && m.message == text,
        );

        if (index != -1) {
          chatMessages[index] = SupportMessage(
            id: sentId,
            userId: 1,
            message: text,
            createdAt: chatMessages[index].createdAt,
            isMine: true,
            isSent: true,
          );
        }
      });
    } on Exception catch (e, st) {
      AppLogger.error(chatLogTag, 'retrySend unexpected error', e, st);
      markChatMessageFailed(text);
    }
  }
}
