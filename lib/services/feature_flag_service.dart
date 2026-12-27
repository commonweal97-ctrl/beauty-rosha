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
  /// Подменяет HTTP-клиент (тесты).
  static http.Client? client;

  /// Базовый URL (тесты).
  static String baseUrl = ApiConfig.baseUrl;
  static Map<String, bool> _flags = {};
  static DateTime? _loadedAt;
  static const Duration _ttl = Duration(seconds: 60);

  /// Сбрасывает кэш флагов (тесты).
  static void reset() {
    client = null;
    baseUrl = ApiConfig.baseUrl;
    _flags = {};
    _loadedAt = null;
  }

  /// Загружает флаги (если TTL истёк) — fire-and-forget, не падает.
  static Future<void> load() async {
    if (_loadedAt != null && DateTime.now().difference(_loadedAt!) < _ttl) {
      return;
    }
    try {
      final httpClient = client ?? http.Client();
      final resp = await httpClient
          .get(
            Uri.parse('$baseUrl/api/features'),
            headers: ApiConfig.defaultHeaders,
          )
          .timeout(ApiConfig.receiveTimeout);
      if (client == null) httpClient.close();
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
