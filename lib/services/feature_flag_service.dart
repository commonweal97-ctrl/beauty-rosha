// lib/services/feature_flag_service.dart
import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// A-5: feature flags для Flutter (GET /api/features).
/// Кэш SharedPreferences (ff:`<name>`), TTL 60с, fallback false.
/// DI seam (setClient/setBaseUrl/reset) — как RumService.
class FeatureFlagService {
  static http.Client? _client;
  static String _baseUrl = ApiConfig.baseUrl;
  static Map<String, bool> _flags = {};
  static DateTime? _loadedAt;
  static const Duration _ttl = Duration(seconds: 60);

  /// Подменяет HTTP-клиент (тесты).
  // ignore: use_setters_to_change_properties (семантика API)
  static void setClient(http.Client? c) => _client = c;

  /// Меняет базовый URL.
  // ignore: use_setters_to_change_properties (семантика API)
  static void setBaseUrl(String url) => _baseUrl = url;

  /// Сбрасывает кэш флагов (тесты).
  static void reset() {
    _client = null;
    _baseUrl = ApiConfig.baseUrl;
    _flags = {};
    _loadedAt = null;
  }

  /// Загружает флаги (если TTL истёк) — fire-and-forget, не падает.
  static Future<void> load() async {
    if (_loadedAt != null && DateTime.now().difference(_loadedAt!) < _ttl) {
      return;
    }
    try {
      final client = _client ?? http.Client();
      final resp = await client
          .get(
            Uri.parse('$_baseUrl/api/features'),
            headers: ApiConfig.defaultHeaders,
          )
          .timeout(ApiConfig.receiveTimeout);
      if (_client == null) client.close();
      if (resp.statusCode >= 400) return;
      final body = jsonDecode(resp.body);
      if (body is! Map) return;
      final raw = body['flags'];
      if (raw is! Map) return;
      final parsed = <String, bool>{};
      raw.forEach((k, v) {
        parsed[k.toString()] = v == true;
      });
      _flags = parsed;
      _loadedAt = DateTime.now();
      final prefs = await SharedPreferences.getInstance();
      for (final e in parsed.entries) {
        await prefs.setBool('ff:${e.key}', e.value);
      }
    } on Exception catch (_) {
      // fire-and-forget
    }
  }

  /// Синхронная проверка (после load). Fallback: SharedPreferences / false.
  static bool isEnabled(String name) {
    if (_flags.containsKey(name)) return _flags[name]!;
    return false;
  }

  /// Для тестов: подгрузить из prefs (если load не успел).
  static Future<bool> isEnabledCached(String name) async {
    if (_flags.containsKey(name)) return _flags[name]!;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('ff:$name') ?? false;
  }
}
