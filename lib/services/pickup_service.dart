import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// ПВЗ: `/api/pickup/*` (P2-APIDUP).
class PickupService {
  PickupService._();

  /// Сбросить выбранный ПВЗ (при смене города/способа).
  static Future<Result<Map<String, dynamic>>> deselect() {
    return ApiService.post('/api/pickup/deselect', {'keep_method': true});
  }
}
