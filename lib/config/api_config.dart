/// Единая точка конфигурации API/URL/города (аналог .env + CityService на бэке).
/// Все данные — из API; здесь только fallback, если API не ответил.
class ApiConfig {
  // ===== URL (APP_URL / CDN_URL из .env) =====
  static const String baseUrl = 'https://xn--80abvyjk6cts.xn--p1ai';
  static const String cdnUrl = 'https://xn--80aaf6ac.xn--80abvyjk6cts.xn--p1ai';
  static const String appUrlCyr = 'https://бьютироща.рф';

  // ===== Города (CityService::DEFAULT_CITY / COURIER_CITIES) =====
  static const String defaultCity = 'Брянск';
  static const List<String> courierCities = ['Брянск', 'Путевка', 'Супонево'];

  // ===== Срок доставки (DeliveryCostService::DEFAULT_DELIVERY_DAYS) =====
  static const String deliveryDays = '3-5 дней';

  // ===== Таймауты =====
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);

  static Map<String, String> get defaultHeaders => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
}
