// lib/providers/cart/cart_card_status.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// A-6: HTTP-запрос статуса Б-карты (loyalty). Без state/notifyListeners —
/// провайдер сам ставит _cardStatus и уведомляет.
class CartCardStatus {
  static const _logTag = 'CartCardStatus';

  /// Возвращает status ('active'/'blocked'/…), null — если ошибка/нет данных.
  static Future<String?> load() async {
    final result = await ApiService.get('/api/loyalty/status');
    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadCardStatus failed: ${result.errorOrNull?.message}',
      );
      return null;
    }
    final data = result.valueOrNull?['data'];
    if (data is! Map) return null;
    return data['status'] as String?;
  }
}
