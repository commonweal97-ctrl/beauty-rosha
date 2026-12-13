// lib/providers/cart/cart_promotions.dart
import 'dart:async';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// A-6: HTTP-расчёт акций корзины. Без state/notifyListeners —
/// провайдер сам применяет promoData к состоянию (_applyPromoData).
class CartPromotions {
  static const _logTag = 'CartPromotions';

  /// POST /api/promotions/cart-by-ids. null — ошибка/невалидный ответ.
  static Future<Map<String, dynamic>?> load(
    List<int> ids,
    Map<String, int> quantities,
  ) async {
    final result = await ApiService.post('/api/promotions/cart-by-ids', {
      'product_ids': ids,
      'quantities': quantities,
    });
    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadPromotions failed: ${result.errorOrNull?.message}',
      );
      return null;
    }
    final promoData = result.valueOrNull?['data'];
    if (promoData is! Map) return null;
    return Map<String, dynamic>.from(promoData);
  }
}
