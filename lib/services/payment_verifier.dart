import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Классификация статуса оплаты (деньги, единый источник).
///
/// Парсит ответ `/api/payment/check-status` и `/api/payment/yandex-pay-check-status`:
/// `status`, `payment_status`, `order_status`. Не делает HTTP — чистая логика.
/// Статус оплаты (единый источник, деньги).
enum PaymentStatus {
  /// Оплата подтверждена (paid/completed).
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
    // payment_status приоритетнее status: /api/orders/status отдаёт status
    // как статус заказа (processing), а payment_status — как статус оплаты.
    final payment = (data['payment_status'] ?? data['status'] ?? '')
        .toString()
        .toLowerCase();
    final order = (data['order_status'] ?? '').toString().toLowerCase();

    // status='processing' у Яндекс Пэй — PROCESSING/WAIT_FOR_COMMIT/AUTHORIZED,
    // деньги ещё не списаны (CAPTURED), это pending, не paid.
    if (payment == 'paid' ||
        payment == 'completed' ||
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
    final c = client ?? http.Client();
    try {
      final endpoint = endpointFor(paymentUrl);
      final uri = Uri.parse('$baseUrl$endpoint').replace(
        queryParameters: {'order_id': orderId.toString(), 'token': token ?? ''},
      );
      final headers = <String, String>{'Accept': 'application/json'};
      if (token != null && token.isNotEmpty) {
        headers['Cookie'] = 'remember_token=$token';
      }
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
    } finally {
      if (client == null) c.close();
    }
  }

  /// Endpoint проверки статуса: Яндекс Пэй → отдельный, остальные → общий.
  static String endpointFor(String paymentUrl) {
    return paymentUrl.contains('yandex-pay')
        ? '/api/payment/yandex-pay-check-status'
        : '/api/payment/check-status';
  }

  /// Проверяет, оплачен ли заказ (fallback на `/api/orders/status`).
  ///
  /// Единый источник для payment_webview и checkout_button (правило 100).
  /// Возвращает `true`, если [classify] дал [PaymentStatus.paid] хотя бы
  /// по одному из endpoint'ов.
  static Future<bool> verifyPaid({
    required String baseUrl,
    required int orderId,
    required String paymentUrl,
    String? token,
    Duration timeout = const Duration(seconds: 5),
    http.Client? client,
  }) async {
    final c = client ?? http.Client();
    try {
      for (final ep in [endpointFor(paymentUrl), '/api/orders/status']) {
        final uri = Uri.parse('$baseUrl$ep').replace(
          queryParameters: {
            'order_id': orderId.toString(),
            'token': token ?? '',
          },
        );
        final headers = <String, String>{'Accept': 'application/json'};
        if (token != null && token.isNotEmpty) {
          headers['Cookie'] = 'remember_token=$token';
        }
        try {
          final resp = await c.get(uri, headers: headers).timeout(timeout);
          if (resp.statusCode == 200) {
            final raw =
                (json.decode(resp.body) as Map<String, dynamic>?) ??
                <String, dynamic>{};
            final nested = raw['data'] is Map<String, dynamic>
                ? raw['data'] as Map<String, dynamic>
                : const <String, dynamic>{};
            final merged = <String, dynamic>{...raw, ...nested};
            if (classify(merged) == PaymentStatus.paid) return true;
          }
        } on Exception {
          // пробуем следующий endpoint
        }
      }
      return false;
    } finally {
      if (client == null) c.close();
    }
  }
}
