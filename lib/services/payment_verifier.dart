/// Классификация статуса оплаты (деньги, единый источник).
///
/// Парсит ответ `/api/payment/check-status` и `/api/payment/yandex-pay-check-status`:
/// `status`, `payment_status`, `order_status`. Не делает HTTP — чистая логика.
enum PaymentStatus { paid, failed, pending }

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
