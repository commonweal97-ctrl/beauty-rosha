// lib/services/delivery_service.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Доставка: исключения (полный день/слоты).
class DeliveryService {
  static const _logTag = 'DeliveryService';

  /// Расписание курьерской доставки: 7 дат × готовые слоты (сервер — единый источник).
  /// cutoff 17:30, исключения и прошедшие слоты уже учтены на сервере.
  static Future<List<Map<String, dynamic>>> courierSlots() async {
    final result = await ApiService.get('/api/delivery/courier-slots');

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'courierSlots() failed: ${result.errorOrNull?.message}',
      );
      return [];
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return [];
    final dates = data['dates'];
    if (dates is! List) return [];

    return dates.whereType<Map<String, dynamic>>().toList();
  }

  /// Проверяет исключения на дату (`/api/admin/delivery-exceptions/check`).
  static Future<Map<String, dynamic>> checkExceptions(String date) async {
    final result = await ApiService.get(
      '/api/admin/delivery-exceptions/check?date=$date',
    );

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'checkExceptions($date) failed: ${result.errorOrNull?.message}',
      );
      return {'full_day_blocked': false, 'blocked_slots': const <dynamic>[]};
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      return {'full_day_blocked': false, 'blocked_slots': const <dynamic>[]};
    }

    return Map<String, dynamic>.from(data);
  }
}
