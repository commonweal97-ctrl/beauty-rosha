// lib/screens/profile/assistant_chat/assistant_chat_controller.dart
// Логика чата «Аля AI» (SSOT: greeting/hint/disclaimer/история — с сервера).
import 'dart:math';

import 'package:beauty_rosha/models/assistant_message.dart';
import 'package:beauty_rosha/services/assistant_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Контроллер чата (state: messages/loading/sending + greeting/hint/disclaimer).
class AssistantChatController extends ChangeNotifier {
  static const _sessionKey = 'assistant_session_id';

  /// Сообщения.
  final List<AssistantMessage> messages = [];

  /// Сессия (гость).
  String sessionId = '';

  /// Приветствие (с сервера).
  String greeting = '';

  /// Подсказка (placeholder, с сервера).
  String hint = '';

  /// Дисклеймер (с сервера).
  String disclaimer = '';

  /// Фразы «думает» (с сервера, SSOT).
  List<String> thinking = const [];

  /// Интервал смены фраз (мс, с сервера).
  int thinkingIntervalMs = 4000;

  /// Загрузка истории.
  bool loading = true;

  /// Отправка.
  bool sending = false;

  /// Инициализация: session_id + история.
  Future<void> init() async {
    sessionId = await _ensureSessionId();
    await loadHistory();
  }

  Future<String> _ensureSessionId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var id = prefs.getString(_sessionKey) ?? '';
      if (id.isEmpty) {
        id =
            'flutter-${Random().nextInt(1 << 32)}-'
            '${DateTime.now().millisecondsSinceEpoch}';
        await prefs.setString(_sessionKey, id);
      }
      return id;
    } on Exception {
      return 'flutter-${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  /// Загрузить историю (greeting/hint/disclaimer — с сервера).
  Future<void> loadHistory() async {
    final res = await AssistantService.history(sessionId: sessionId);
    if (res.isSuccess) {
      final d = res.valueOrNull ?? <String, dynamic>{};
      final raw = d['messages'];
      final list = <AssistantMessage>[];
      if (raw is List) {
        for (final m in raw) {
          if (m is Map<String, dynamic>) {
            list.add(AssistantMessage.fromJson(m));
          }
        }
      }
      messages
        ..clear()
        ..addAll(list);
      greeting = d['greeting']?.toString() ?? greeting;
      hint = d['hint']?.toString() ?? hint;
      disclaimer = d['disclaimer']?.toString() ?? disclaimer;
      final rawThinking = d['thinking'];
      if (rawThinking is List) {
        final arr = rawThinking
            .whereType<String>()
            .where((t) => t.isNotEmpty)
            .toList();
        if (arr.isNotEmpty) thinking = arr;
      }
      final rawInterval = d['thinking_interval_ms'];
      if (rawInterval is num && rawInterval >= 500) {
        thinkingIntervalMs = rawInterval.round();
      }
      if (list.isEmpty && greeting.isNotEmpty) {
        messages.add(AssistantMessage(role: 'assistant', text: greeting));
      }
    }
    loading = false;
    notifyListeners();
  }

  /// Отправить сообщение.
  Future<void> send(String text) async {
    final t = text.trim();
    if (t.isEmpty || sending) return;
    messages.add(AssistantMessage(role: 'user', text: t));
    sending = true;
    notifyListeners();

    final res = await AssistantService.chat(t, sessionId);
    if (res.isSuccess) {
      final d = res.valueOrNull ?? <String, dynamic>{};
      final rawProducts = d['products'];
      final products = <AssistantProduct>[];
      if (rawProducts is List) {
        for (final p in rawProducts) {
          if (p is Map<String, dynamic>) {
            products.add(AssistantProduct.fromJson(p));
          }
        }
      }
      messages.add(
        AssistantMessage(
          role: 'assistant',
          text: d['text']?.toString() ?? '',
          products: products,
          searchUrl: d['search_url']?.toString(),
        ),
      );
    } else {
      final err = res.errorOrNull;
      messages.add(
        AssistantMessage(
          role: 'assistant',
          text: err?.userMessage ?? 'Ошибка сети. Попробуйте ещё раз.',
        ),
      );
    }
    sending = false;
    notifyListeners();
  }
}
