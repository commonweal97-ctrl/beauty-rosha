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

  /// Endpoint проверки статуса: Яндекс Пэй → отдельный, остальные → общий.
  static String endpointFor(String paymentUrl) {
    return paymentUrl.contains('yandex-pay')
        ? '/api/payment/yandex-pay-check-status'
        : '/api/payment/check-status';
  }
}
