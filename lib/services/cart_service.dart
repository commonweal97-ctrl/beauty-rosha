// lib/services/cart_service.dart
import 'dart:async';

import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Корзина: add/remove/update/sync (`/api/cart/*`, §2.5).
class CartService {
  /// Добавить товар.
  static Future<Result<Map<String, dynamic>>> addToCart(
    int productId, {
    int quantity = 1,
  }) async {
    final res = await ApiService.post('/api/cart/add', {
      'product_id': productId,
      'quantity': quantity,
    });
    if (res.isSuccess) {
      unawaited(_logAction('add_to_cart', productId, {'qty': quantity}));
    }
    return res;
  }

  /// Удалить товар.
  static Future<Result<Map<String, dynamic>>> removeFromCart(
    int productId,
  ) async {
    final res = await ApiService.post('/api/cart/remove', {
      'product_id': productId,
    });
    if (res.isSuccess) {
      unawaited(_logAction('remove_from_cart', productId, null));
    }
    return res;
  }

  /// Обновить количество.
  static Future<Result<Map<String, dynamic>>> updateQuantity(
    int productId,
    int quantity,
  ) async {
    return ApiService.post('/api/cart/update', {
      'product_id': productId,
      'quantity': quantity,
    });
  }

  /// Товары корзины.
  static Future<Result<Map<String, dynamic>>> getItems() async {
    // SSOT: корзина — деньги, всегда свежая.
    // (кэш 60с = старый пустой ответ после логина)
    return ApiService.get('/api/cart/items', forceRefresh: true);
  }

  /// Удалить несколько.
  static Future<Result<Map<String, dynamic>>> removeMultiple(
    List<int> productIds,
  ) async {
    return ApiService.post('/api/cart/remove-multiple', {
      'product_ids': productIds,
    });
  }

  /// Синхронизировать (гость → юзер).
  static Future<Result<Map<String, dynamic>>> syncCart(
    List<Map<String, dynamic>> items,
  ) async {
    return ApiService.post('/api/cart/sync', {'items': items});
  }

  /// Fire-and-forget: лог действия пользователя → /api/log/action (шаг 5c).
  static Future<void> _logAction(
    String action,
    int? entityId,
    Map<String, dynamic>? payload,
  ) async {
    try {
      await ApiService.post('/api/log/action', {
        'action': action,
        'entity_type': 'product',
        'entity_id': ?entityId,
        'payload': ?payload,
      });
    } on Exception catch (_) {
      // silent: лог не должен ломать UX
    }
  }
}
