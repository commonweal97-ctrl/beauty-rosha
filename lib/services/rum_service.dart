// lib/services/rum_service.dart
import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/services/feature_flag_service.dart';
import 'package:http/http.dart' as http;

/// G-1 RUM: startup-метрики Flutter → POST /api/metrics/rum (fire-and-forget).
/// Backend: e94e3879 (cron/rum_aggregate → /admin/health).
class RumService {
  /// Подменяет HTTP-клиент (тесты).
  static http.Client? client;

  /// Базовый URL (тесты).
  static String baseUrl = ApiConfig.baseUrl;

  /// Сброс (тесты).
  static void reset() {
    client = null;
    baseUrl = ApiConfig.baseUrl;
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
      final httpClient = client ?? http.Client();
      final resp = await httpClient
          .post(
            Uri.parse('$baseUrl/api/metrics/rum'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 3));
      if (client == null) httpClient.close();
      if (resp.statusCode >= 400) {
        // fire-and-forget: не падаем, не логируем шум
      }
    } on Exception catch (_) {
      // fire-and-forget
    }
  }
}
