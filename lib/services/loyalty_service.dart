// lib/services/loyalty_service.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Программа лояльности (Б-карта, активация, статус).
class LoyaltyService {
  static const _logTag = 'LoyaltyService';

  /// Статус программы лояльности. При ошибке — пустая Map.
  static Future<Map<String, dynamic>> getStatus({
    bool forceRefresh = false,
  }) async {
    final result = await ApiService.get(
      '/api/loyalty/status',
      forceRefresh: forceRefresh,
    );

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'getStatus failed: ${result.errorOrNull?.message}',
      );
      return {};
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return {};

    return Map<String, dynamic>.from(data);
  }

  /// Активация программы лояльности.
  static Future<Result<Map<String, dynamic>>> activate() async {
    return ApiService.post('/api/loyalty/activate', {});
  }

  /// Создание платежа для программы лояльности.
  static Future<Result<Map<String, dynamic>>> createPayment() async {
    return ApiService.post('/api/loyalty/create-payment', {});
  }
}
