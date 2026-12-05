// lib/services/delivery_service.dart
import '../core/app_logger.dart';
import 'api_service.dart';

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

    return dates
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<Map<String, dynamic>> checkExceptions(String date) async {
    final result = await ApiService.get(
      '/api/admin/delivery-exceptions/check?date=$date',
    );

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'checkExceptions($date) failed: ${result.errorOrNull?.message}',
      );
      return {'full_day_blocked': false, 'blocked_slots': []};
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      return {'full_day_blocked': false, 'blocked_slots': []};
    }

    return Map<String, dynamic>.from(data);
  }
}
