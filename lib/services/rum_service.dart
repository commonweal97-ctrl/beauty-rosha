// lib/services/rum_service.dart
import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/services/feature_flag_service.dart';
import 'package:http/http.dart' as http;

/// G-1 RUM: startup-метрики Flutter → POST /api/metrics/rum (fire-and-forget).
/// Backend: e94e3879 (cron/rum_aggregate → /admin/health).
class RumService {
  static http.Client? _client;
  static String _baseUrl = ApiConfig.baseUrl;

  /// Для тестов (DI seam, как в ApiService.setClient).
  // ignore: use_setters_to_change_properties (семантика API)
  static void setClient(http.Client? c) => _client = c;

  /// Базовый URL (тесты).
  // ignore: use_setters_to_change_properties (семантика API)
  static void setBaseUrl(String url) => _baseUrl = url;

  /// Сброс (тесты).
  static void reset() {
    _client = null;
    _baseUrl = ApiConfig.baseUrl;
  }

  /// Замер cold start → отправка (не ждём, не падаем).
  static void reportStartup({
    required int coldStartMs,
    int? ttfbMs,
    int? firstFrameMs,
  }) {
    if (!FeatureFlagService.isEnabled('rum_enabled')) return;
    final payload = <String, dynamic>{
      'platform': 'flutter',
      'metric': 'startup',
      'cold_start_ms': coldStartMs,
      'ttfb_ms': ?ttfbMs,
      'first_frame_ms': ?firstFrameMs,
      'ts': DateTime.now().toUtc().toIso8601String(),
    };
    unawaited(_post(payload));
  }

  static Future<void> _post(Map<String, dynamic> payload) async {
    try {
      final client = _client ?? http.Client();
      final resp = await client
          .post(
            Uri.parse('$_baseUrl/api/metrics/rum'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 3));
      if (_client == null) client.close();
      if (resp.statusCode >= 400) {
        // fire-and-forget: не падаем, не логируем шум
      }
    } on Exception catch (_) {
      // fire-and-forget
    }
  }
}
