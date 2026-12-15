import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/live_activity_bridge.dart';

/// Синхронизация Live Activity (iOS) по данным заказа.
///
/// Вся логика (eligibility, stage, subtitle, progress) — на бэке;
/// сервис читает `order['live_activity']` и передаёт в нативный бридж.
class LiveActivityService {
  /// DI-seam (тесты): синхронизация активности.
  static Future<bool> Function(Map<String, dynamic> state) syncFn =
      LiveActivityBridge.syncOrderActivity;

  /// DI-seam (тесты): остановка активности.
  static Future<bool> Function(int orderId) stopFn =
      LiveActivityBridge.stopOrderActivity;

  /// Сброс DI-seam к боевым функциям.
  static void resetSeams() {
    syncFn = LiveActivityBridge.syncOrderActivity;
    stopFn = LiveActivityBridge.stopOrderActivity;
  }

  /// Синхронизирует Live Activity (или останавливает, если не eligible).
  static Future<void> sync(Map<String, dynamic> order) async {
    final orderIdRaw = order['id'];
    final orderId = orderIdRaw is int
        ? orderIdRaw
        : int.tryParse(orderIdRaw?.toString() ?? '') ?? 0;
    if (orderId <= 0) return;

    final la = order['live_activity'];
    if (la is! Map || la['eligible'] != true) {
      await stopFn(orderId);
      return;
    }

    await ApiService.loadCookies();
    final authHeaders = <String, String>{
      'User-Agent': 'BeautyRosha/1.0 (Flutter; Dart)',
    };
    final cookieStr = ApiService.cookies;
    if (cookieStr != null && cookieStr.isNotEmpty) {
      authHeaders['Cookie'] = cookieStr;
      for (final part in cookieStr.split('; ')) {
        if (part.startsWith('csrf_token=')) {
          authHeaders['X-CSRF-Token'] = part.replaceFirst('csrf_token=', '');
          break;
        }
      }
    }

    await syncFn({
      'order_id': orderId,
      'order_number': (la['order_number'] ?? orderId).toString(),
      'stage_code': (la['stage_code'] ?? 'shipping').toString(),
      'title': (la['title'] ?? 'Курьер в пути').toString(),
      'subtitle': (la['subtitle'] ?? '').toString(),
      'address': (la['address'] ?? '').toString(),
      'progress': (la['progress'] as num?)?.toDouble() ?? 0.75,
      'delivery_type': (la['delivery_type'] ?? 'courier').toString(),
      'provider': (la['provider'] ?? 'local').toString(),
      'headers': authHeaders,
    });
  }
}
