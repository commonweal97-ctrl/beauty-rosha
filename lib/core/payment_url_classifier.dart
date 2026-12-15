/// Классификация URL оплаты (success / возврат).
///
/// Вынесено из payment_webview_screen
/// (правило 100 — новый слой удаляет старый).
library;

/// Возвращает true, если [url] — success-страница оплаты.
bool isPaymentSuccessUrl(String url) {
  return url.contains('/thank-you') && url.contains('paid=1') ||
      url.contains('pay.modulbank.ru/success') ||
      url.contains('transaction_id=') && url.contains('success') ||
      url.contains('/profile/orders') && url.contains('paid=') ||
      url.contains('podeli-success') && url.contains('order_id=');
}

/// Возвращает true, если [url] — страница возврата (checkout/thank-you/...).
bool isReturnUrl(String url) {
  return url.contains('/checkout') ||
      url.contains('/thank-you') ||
      url.contains('podeli-success') ||
      url.contains('modulbank.ru/success') ||
      url.contains('/profile/orders');
}
