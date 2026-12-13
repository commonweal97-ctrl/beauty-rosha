/// Единая точка конфигурации API/URL/города (аналог .env + CityService на бэке).
/// Все данные — из API; здесь только fallback, если API не ответил.
class ApiConfig {
  // ===== URL (APP_URL / CDN_URL из .env) =====
  /// Базовый URL API (прод).
  static const String baseUrl = 'https://xn--80abvyjk6cts.xn--p1ai';

  /// Базовый URL CDN.
  static const String cdnUrl = 'https://xn--80aaf6ac.xn--80abvyjk6cts.xn--p1ai';

  /// Публичный URL сайта (кириллица).
  static const String appUrlCyr = 'https://бьютироща.рф';

  // ===== Города (CityService::DEFAULT_CITY / COURIER_CITIES) =====
  /// Город по умолчанию.
  static const String defaultCity = 'Брянск';

  /// Города с курьерской доставкой.
  static const List<String> courierCities = ['Брянск', 'Путевка', 'Супонево'];

  // ===== Срок доставки (DeliveryCostService::DEFAULT_DELIVERY_DAYS) =====
  /// Срок доставки (отображение).
  static const String deliveryDays = '3-5 дней';

  // ===== Таймауты =====
  /// Таймаут соединения.
  static const Duration connectTimeout = Duration(seconds: 10);

  /// Таймаут получения ответа.
  static const Duration receiveTimeout = Duration(seconds: 10);

  /// HTTP-заголовки по умолчанию (JSON + UA).
  static Map<String, String> get defaultHeaders => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
}
