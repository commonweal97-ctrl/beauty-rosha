import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api/api_error_mapper.dart';
import 'package:http/http.dart' as http;

/// Health-check доступности API (таймер, доступность, слушатели).
class ApiHealth {
  static const _logTag = 'ApiHealth';
  static const _connectionTimeout = Duration(seconds: 5);
  static const _okInterval = Duration(seconds: 60);
  static const _failInterval = Duration(seconds: 5);

  static http.Client? _client;
  static String _baseUrl = '';
  static Map<String, String> Function()? _headersFn;

  static bool _isAvailable = true;
  static int _consecutiveFailures = 0;
  static const int _failureThreshold = 2;

  static Timer? _timer;
  static bool _active = false;

  static final List<
    void Function({required bool isAvailable, required bool isBlocking})
  >
  _listeners = [];

  /// Текущая доступность API.
  static bool get isAvailable => _isAvailable;

  /// Настроить health-check (клиент/URL/заголовки из ApiService).
  static void configure({
    required http.Client client,
    required String baseUrl,
    required Map<String, String> Function() headersFn,
  }) {
    _client = client;
    _baseUrl = baseUrl;
    _headersFn = headersFn;
  }

  /// Подписка на изменение доступности.
  static void addListener(
    void Function({required bool isAvailable, required bool isBlocking})
    listener,
  ) {
    _listeners.add(listener);
  }

  /// Отписка.
  static void removeListener(
    void Function({required bool isAvailable, required bool isBlocking})
    listener,
  ) {
    _listeners.remove(listener);
  }

  /// Проверить доступность (GET /api/health).
  static Future<bool> check() async {
    final client = _client;
    if (client == null) return _isAvailable;
    try {
      final uri = Uri.parse('$_baseUrl/api/health');
      final headers = _headersFn?.call() ?? const <String, String>{};
      final response = await client
          .get(uri, headers: headers)
          .timeout(_connectionTimeout);
      final ok = response.statusCode == 200;
      _notify(ok, false);
      _scheduleNext();
      return ok;
    } on Exception catch (e) {
      _notify(false, ApiErrorMapper.isBlockingError(e));
      _scheduleNext();
      return false;
    }
  }

  /// Сброс доступности (logout/clearSession — до первой проверки).
  static void resetAvailability() {
    _isAvailable = true;
    _consecutiveFailures = 0;
  }

  /// Запустить периодический health-check.
  static void start() {
    _active = true;
    _timer?.cancel();
    _scheduleNext();
  }

  /// Остановить health-check.
  static void stop() {
    _active = false;
    _timer?.cancel();
    _timer = null;
  }

  static void _scheduleNext() {
    if (!_active) return;
    _timer?.cancel();
    final interval = _isAvailable ? _okInterval : _failInterval;
    _timer = Timer(interval, check);
  }

  static void _notify(bool isAvailable, bool isBlocking) {
    if (isAvailable) {
      _consecutiveFailures = 0;
    } else {
      _consecutiveFailures++;
      if (_consecutiveFailures < _failureThreshold) {
        return;
      }
    }
    if (_isAvailable == isAvailable) return;

    _isAvailable = isAvailable;
    for (final l in List.of(_listeners)) {
      try {
        l(isAvailable: isAvailable, isBlocking: isBlocking);
      } on Exception catch (e, st) {
        AppLogger.error(_logTag, 'availability listener failed', e, st);
      }
    }
  }
}
