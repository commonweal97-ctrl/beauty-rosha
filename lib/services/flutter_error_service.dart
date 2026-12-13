// lib/services/flutter_error_service.dart
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Отправка Flutter-ошибок на сервер (таблица js_errors, platform='flutter').
/// Видны в /admin/health рядом с JS-ошибками.
///
/// Fire-and-forget: не блокирует UI, сетевые ошибки глотаются
/// (если сервер недоступен — теряем лог, но приложение работает).
class FlutterErrorService {
  FlutterErrorService._();

  static const _logTag = 'FlutterErrorService';

  /// Отправить ошибку на сервер. Никогда не бросает.
  static Future<void> report(
    Object error,
    StackTrace? stack, {
    String? reason,
    String? pageUrl,
  }) async {
    try {
      final message = reason != null ? '$reason: $error' : error.toString();
      final body = <String, dynamic>{
        'message': message.length > 1900 ? message.substring(0, 1900) : message,
        'stack': (stack?.toString() ?? '').substring(
          0,
          (stack?.toString().length ?? 0) > 4900
              ? 4900
              : (stack?.toString().length ?? 0),
        ),
        'source': 'lib/main.dart',
        'line': 0,
        'col': 0,
        'page_url': pageUrl ?? '',
        'platform': 'flutter',
      };

      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/api/js-error'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 5));

      if (kDebugMode) {
        debugPrint(
          '[$_logTag] sent ${response.statusCode}: '
          '${message.substring(0, message.length > 80 ? 80 : message.length)}',
        );
      }
    } on Exception catch (e) {
      // Тихо: лог-канал не должен ронять приложение.
      if (kDebugMode) debugPrint('[$_logTag] send failed: $e');
    }
  }
}
