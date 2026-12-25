import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Валюта пользователя: `/api/currency/set` (P2-APIDUP).
class CurrencyService {
  CurrencyService._();

  /// Установить валюту на сервере.
  static Future<Result<Map<String, dynamic>>> setCurrency(String currency) {
    return ApiService.post('/api/currency/set', {'currency': currency});
  }
}
