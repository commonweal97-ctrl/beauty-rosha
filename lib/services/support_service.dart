import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Сервис поддержки: единая точка вызовов /api/support/*.
class SupportService {
  /// Переоткрыть закрытый тикет (toggle-status).
  static Future<Result<Map<String, dynamic>>> toggleStatus(int ticketId) {
    return ApiService.post('/api/support/toggle-status', {
      'ticket_id': ticketId,
    });
  }
}
