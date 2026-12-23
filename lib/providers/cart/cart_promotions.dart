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

  /// A-6: применить promoData к state (без state/notifyListeners).
  static Map<String, dynamic> apply(Map<String, dynamic> promoData) {
    double d(dynamic v) => ((v as num?) ?? 0).toDouble();
    final isGuest = (promoData['is_guest'] as bool?) ?? false;
    final sum = promoData['summary'] is Map
        ? Map<String, dynamic>.from(promoData['summary'] as Map)
        : null;
    return {
      'isGuest': isGuest,
      'totalPrice': d(sum?['subtotal'] ?? promoData['total_price']),
      'totalOldPrice': d(promoData['total_old_price']),
      'saleDiscount': d(sum?['sale_discount'] ?? promoData['sale_discount']),
      'potentialCardDiscount': d(promoData['potential_card_discount']),
      'promoDiscount': d(sum?['promo_discount'] ?? promoData['promo_discount']),
      'firstOrderDiscount': d(promoData['first_order_discount']),
      'firstOrderInfo': promoData['first_order_info'] as Map<String, dynamic>?,
      'finalTotal': d(sum?['total'] ?? promoData['final_total']),
      'hasCard': (promoData['has_card'] as bool?) ?? false,
      'cardDiscount': isGuest
          ? 0.0
          : d(sum?['card_discount'] ?? promoData['card_discount']),
      'freeItems': promoData['free_items'],
      'promoProducts': promoData['promo_products'],
      'prices': promoData['prices'],
    };
  }
}
