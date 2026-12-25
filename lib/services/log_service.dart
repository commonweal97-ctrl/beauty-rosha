import 'package:beauty_rosha/services/api_service.dart';

/// Fire-and-forget лог действий пользователя → `/api/log/action`.
///
/// Централизованная точка (P2-APIDUP): endpoint `/api/log/action`
/// больше не хардкодится в экранах/сервисах.
class LogService {
  LogService._();

  /// Логирует действие. Никогда не бросает — лог не должен ломать UX.
  static Future<void> logAction(
    String action, {
    String entityType = 'product',
    int? entityId,
    Map<String, dynamic>? payload,
  }) async {
    try {
      await ApiService.post('/api/log/action', {
        'action': action,
        'entity_type': entityType,
        'entity_id': ?entityId,
        'payload': ?payload,
      });
    } on Exception catch (_) {
      // silent: лог не должен ломать UX
    }
  }
}
