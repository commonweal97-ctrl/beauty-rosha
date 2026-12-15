/// Банковские deep links (СБП, банковские приложения).
///
/// Вынесено из payment_webview_screen
/// (правило 100 — новый слой удаляет старый).
library;

/// Возвращает true, если [url] — банковский deep link (СБП/банк-приложение).
bool isBankDeepLink(String url) {
  if (url.contains('qr.nspk.ru')) return true;
  if (url.contains('sbp.nspk.ru')) return true;

  const bankSchemes = [
    'sberbank://',
    'sbp://',
    'tbanksbp://',
    'tinkoffbank://',
    'openbank://',
    'vtb://',
    'alfa://',
    'raiffeisen://',
    'gazprombank://',
    'psb://',
    'rshb://',
    'mirpay://',
  ];

  for (final scheme in bankSchemes) {
    if (url.startsWith(scheme)) return true;
  }

  if (url.contains('://') && url.toLowerCase().contains('bank')) {
    final scheme = url.split('://').first;
    if (scheme != 'http' && scheme != 'https') return true;
  }

  return false;
}
