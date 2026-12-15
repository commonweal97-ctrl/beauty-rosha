// lib/screens/profile/order_detail_actions.dart
import 'package:beauty_rosha/config/api_config.dart';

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
  static String? trackingUrl({
    required String provider,
    required Map<String, dynamic> response,
    required Map<String, dynamic> order,
  }) {
    final custom = order['custom_tracking_url'];
    final customUrl = custom is String ? custom : null;
    switch (provider) {
      case 'cdek':
        final n = response['cdek_number'];
        if (n is! String || n.isEmpty) return null;
        return 'https://www.cdek.ru/ru/tracking/?order_id=$n';
      case 'russian_post':
        final n = response['tracking_number'];
        if (n is String && n.isNotEmpty) {
          return 'https://www.pochta.ru/tracking#$n';
        }
        return customUrl;
      case 'ozon':
        final u = response['tracking_url'];
        return u is String && u.isNotEmpty ? u : customUrl;
      case 'fivepost':
        if (customUrl != null && customUrl.isNotEmpty) {
          return customUrl;
        }
        final s = order['fivepost_sender_order_id'];
        if (s == null || s.toString().isEmpty) return null;
        return 'https://fivepost.ru/tracking/$s';
      case 'yandex':
        return customUrl;
    }
    return customUrl;
  }
}
