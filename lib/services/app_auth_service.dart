// lib/services/app_auth_service.dart
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Web-auth flow (app-init / app-poll) — SSOT для экранов входа.
class AppAuthService {
  /// Начать web-auth: POST /api/auth/app-init → Result<Map> (data).
  static Future<Result<Map<String, dynamic>>> appInit({
    required String deviceId,
    required String deviceName,
  }) {
    return ApiService.post('/api/auth/app-init', {
      'device_id': deviceId,
      'device_name': deviceName,
    });
  }

  /// Поллинг статуса: GET /api/auth/app-poll?state=... → Result<Map> (data).
  static Future<Result<Map<String, dynamic>>> appPoll(String state) {
    return ApiService.get('/api/auth/app-poll', queryParams: {'state': state});
  }
}
