// lib/providers/cart/cart_login_sync.dart
import 'dart:async';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/crashlytics_service.dart';

/// A-6: оркестрация синхронизации гостевой корзины при логине.
/// Без state/notifyListeners — провайдер сам обновляет state и уведомляет.
class CartLoginSync {
  static const _logTag = 'CartLoginSync';

  /// Синхронизировать гостевую корзину (items) при логине.
  static Future<bool> syncOnLogin({
    required Map<int, int> items,
    required Future<Result<Map<String, dynamic>>> Function(
      List<Map<String, dynamic>>,
    )
    syncFn,
    required Future<void> Function() loadFullFn,
    required Future<void> Function() clearLocalFn,
  }) async {
    if (items.isNotEmpty) {
      try {
        await CrashlyticsService.log(
          'Cart sync on login: ${items.length} items',
        );
        final syncItems = items.entries
            .map((e) => {'product_id': e.key, 'quantity': e.value})
            .toList();
        final result = await syncFn(syncItems);
        if (result.isFailure) {
          AppLogger.warning(
            _logTag,
            'sync on login failed: ${result.errorOrNull?.message}',
          );
        }
      } on Exception catch (e, stackTrace) {
        await CrashlyticsService.recordError(
          e,
          stackTrace,
          reason: 'Cart sync on login failed',
        );
      }
    }
    await loadFullFn();
    await clearLocalFn();
    return true;
  }
}
