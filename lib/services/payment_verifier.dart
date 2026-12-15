import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Классификация статуса оплаты (деньги, единый источник).
///
/// Парсит ответ `/api/payment/check-status` и `/api/payment/yandex-pay-check-status`:
/// `status`, `payment_status`, `order_status`. Не делает HTTP — чистая логика.
/// Статус оплаты (единый источник, деньги).
enum PaymentStatus {
  /// Оплата подтверждена (paid/completed/processing).
  paid,

  /// Оплата отклонена (failed/cancelled).
  failed,

  /// Ожидает подтверждения (pending).
  pending,
}

/// Классификация статуса оплаты (деньги, единый источник).
///
/// Парсит ответ `/api/payment/check-status` и `/api/payment/yandex-pay-check-status`:
/// `status`, `payment_status`, `order_status`. Не делает HTTP — чистая логика.
class PaymentVerifier {
  const PaymentVerifier._();

  /// Классифицирует JSON-ответ в [PaymentStatus].
  static PaymentStatus classify(Map<String, dynamic> data) {
    final payment = (data['status'] ?? data['payment_status'] ?? '')
        .toString()
        .toLowerCase();
    final order = (data['order_status'] ?? '').toString().toLowerCase();

    if (payment == 'paid' ||
        payment == 'completed' ||
        payment == 'processing' ||
        order == 'processing' ||
        order == 'completed') {
      return PaymentStatus.paid;
    }
    if (payment == 'failed' || payment == 'cancelled' || order == 'cancelled') {
      return PaymentStatus.failed;
    }
    return PaymentStatus.pending;
  }

  /// Проверяет статус оплаты (HTTP + classify).
  /// Единый источник для payment_webview.
  /// Возвращает [PaymentStatus.pending] при ошибках сети/таймауте/не-200.
  static Future<PaymentStatus> checkStatus({
    required String baseUrl,
    required String paymentUrl,
    required int orderId,
    String? token,
    http.Client? client,
  }) async {
    try {
      final endpoint = endpointFor(paymentUrl);
      final uri = Uri.parse('$baseUrl$endpoint').replace(
        queryParameters: {'order_id': orderId.toString(), 'token': token ?? ''},
      );
      final headers = <String, String>{'Accept': 'application/json'};
      if (token != null && token.isNotEmpty) {
        headers['Cookie'] = 'remember_token=$token';
      }
      final c = client ?? http.Client();
      final response = await c
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return PaymentStatus.pending;
      final data =
          (json.decode(response.body) as Map<String, dynamic>?) ??
          <String, dynamic>{};
      return classify(data);
    } on Exception {
      return PaymentStatus.pending;
    }
  }

  /// Endpoint проверки статуса: Яндекс Пэй → отдельный, остальные → общий.
  static String endpointFor(String paymentUrl) {
    return paymentUrl.contains('yandex-pay')
        ? '/api/payment/yandex-pay-check-status'
        : '/api/payment/check-status';
  }
}
