// lib/screens/profile/order_detail_actions.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/models/cancellation_info.dart';
import 'package:beauty_rosha/models/tracking_data.dart';
import 'package:beauty_rosha/screens/profile/order_detail_outcomes.dart';
import 'package:beauty_rosha/services/auth_service.dart';
import 'package:beauty_rosha/services/orders_api.dart';

/// Действия по заказу: чистые функции (URL оплаты, трекинг).
class OrderDetailActions {
  const OrderDetailActions._();

  /// URL оплаты для метода: podeli / yandex_split / card.
  static String buildPaymentUrl({
    required int orderId,
    required double total,
    required String method,
    required String token,
  }) {
    final amount = total.toInt();
    if (method == 'podeli') {
      return '${ApiConfig.baseUrl}/api/payment/podeli-pay?order_id=$orderId&amount=$amount&token=$token';
    }
    if (method == 'yandex_split') {
      return '${ApiConfig.baseUrl}/api/payment/yandex-pay?order_id=$orderId&amount=$amount&token=$token';
    }
    return '${ApiConfig.baseUrl}/api/payment/pay?order_id=$orderId&amount=$amount&token=$token';
  }

  /// URL трекинга по провайдеру (cdek/russian_post/ozon/fivepost/yandex).
  ///
  /// [data] — ответ `/api/orders/track` (TrackingData).
  /// [customTrackingUrl] / [fivepostSenderOrderId] — из заказа (order Map).
  static String? trackingUrl({
    required String provider,
    required TrackingData data,
    String? customTrackingUrl,
    String? fivepostSenderOrderId,
  }) {
    final customUrl = (customTrackingUrl ?? '').isNotEmpty
        ? customTrackingUrl
        : null;
    switch (provider) {
      case 'cdek':
        final n = data.cdekNumber;
        if (n == null || n.isEmpty) return null;
        return 'https://www.cdek.ru/ru/tracking/?order_id=$n';
      case 'russian_post':
        final n = data.trackingNumber;
        if (n != null && n.isNotEmpty) {
          return 'https://www.pochta.ru/tracking#$n';
        }
        return customUrl;
      case 'ozon':
        final u = data.trackingUrl;
        return u != null && u.isNotEmpty ? u : customUrl;
      case 'fivepost':
        if (customUrl != null) return customUrl;
        final s = (fivepostSenderOrderId ?? '').trim();
        if (s.isEmpty) return null;
        return 'https://fivepost.ru/tracking/$s';
      case 'yandex':
        return customUrl;
    }
    return customUrl;
  }

  /// Preview отмены заказа.
  static Future<Outcome<CancellationInfo>> cancelPreview(int orderId) async {
    return Outcome.fromResult(await OrdersApi.cancelPreview(orderId));
  }

  /// Отменить заказ.
  static Future<Outcome<void>> cancel(int orderId) async {
    return Outcome.fromResult(await OrdersApi.cancel(orderId));
  }

  /// Сменить способ оплаты на «При получении» (cod).
  static Future<Outcome<void>> setCod(int orderId) async {
    return Outcome.fromResult(await OrdersApi.setPaymentMethod(orderId, 'cod'));
  }

  /// Трекинг заказа.
  static Future<Outcome<TrackingData>> track(int orderId) async {
    final result = await OrdersApi.track(orderId);
    return Outcome.fromResult(result.map(TrackingData.fromJson));
  }

  /// Актуальный remember_token (current → refresh → current).
  static Future<Outcome<String>> refreshPaymentToken() async {
    var token = await AuthService.currentToken();
    final refreshed = await AuthService.refreshToken();
    if (refreshed != null && refreshed.isNotEmpty) token = refreshed;
    if (token.isEmpty) {
      return const Outcome.failure(ServerError('Ошибка авторизации'));
    }
    return Outcome.success(token);
  }
}
