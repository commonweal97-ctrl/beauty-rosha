// lib/services/assistant_service.dart
// Сервис ассистента «Аля AI» (SSOT — как SupportService): единая точка
// вызовов /api/assistant/*.
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Сервис ассистента: /api/assistant/chat + /api/assistant/history.
class AssistantService {
  /// Отправить сообщение. Возвращает
  /// {text, products, tool, session_id, trace_id}.
  static Future<Result<Map<String, dynamic>>> chat(
    String message,
    String sessionId,
  ) async {
    final r = await ApiService.post('/api/assistant/chat', {
      'message': message,
      'session_id': sessionId,
    });
    return r.map(_unwrapData);
  }

  /// Развернуть конверт {success, data} -> data (SSOT — сервис знает формат).
  static Map<String, dynamic> _unwrapData(Map<String, dynamic> root) {
    final d = root['data'];
    if (d is Map<String, dynamic>) return d;
    return root;
  }

  /// История сессии. Auth (userId) -> по user_id (без sessionId);
  /// гость -> session_id.
  /// Ответ: {messages, session_id, greeting?, hint?, disclaimer}.
  static Future<Result<Map<String, dynamic>>> history({
    String? sessionId,
  }) async {
    final r = await ApiService.get(
      '/api/assistant/history',
      queryParams: sessionId != null ? {'session_id': sessionId} : null,
    );
    return r.map(_unwrapData);
  }
}
