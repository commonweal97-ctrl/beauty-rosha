/// Кэшированный GET-ответ (data + timestamp + TTL).
class CachedResponse {
  /// Создаёт кэш-запись.
  CachedResponse(this.data, {required this.ttl}) : timestamp = DateTime.now();

  /// Данные ответа.
  final Map<String, dynamic> data;

  /// Время создания.
  final DateTime timestamp;

  /// Время жизни.
  final Duration ttl;

  /// Истёк ли кэш.
  bool get isExpired => DateTime.now().difference(timestamp) > ttl;
}
