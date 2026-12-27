import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:sentry_flutter/sentry_flutter.dart';

/// HTTP-клиент с логированием запросов/ответов и Sentry (сеть/5xx).
class LoggingHttpClient extends http.BaseClient {
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    const logEnabled = kDebugMode;
    final method = request.method;
    final url = request.url.toString();
    final isOrders = url.contains('/api/orders/');

    if (logEnabled) {
      debugPrint('━━━ [HTTP ->] $method $url');
      if (isOrders) {
        debugPrint('    headers: ${jsonEncode(request.headers)}');
        if (request is http.Request && request.body.isNotEmpty) {
          _safeBodyLog('REQ', request.body);
        }
      }
    }

    http.StreamedResponse streamed;
    try {
      streamed = await _inner.send(request);
    } catch (e, st) {
      // Сеть/таймаут/DNS — Sentry (HTTP-ошибка до ответа)
      unawaited(
        Sentry.captureException(
          e,
          stackTrace: st,
          withScope: (scope) {
            scope
              ..setTag('http.method', method)
              ..setTag('http.url', url)
              ..setTag('http.error', 'network');
          },
        ),
      );
      rethrow;
    }

    // 5xx (сервер) → Sentry. 4xx (клиент) — не шлём (401/403 — норма).
    if (streamed.statusCode >= 500) {
      unawaited(
        Sentry.captureMessage(
          'HTTP ${streamed.statusCode} $method $url',
          level: SentryLevel.error,
        ),
      );
    }

    if (logEnabled) {
      final bytes = await streamed.stream.toBytes();
      final bodyStr = utf8.decode(bytes, allowMalformed: true);
      debugPrint('━━━ [HTTP <-] ${streamed.statusCode} $url');
      if (isOrders || streamed.statusCode >= 400) {
        _safeBodyLog('RESP', bodyStr);
      }
      return http.StreamedResponse(
        Stream.value(bytes),
        streamed.statusCode,
        contentLength: streamed.contentLength,
        request: streamed.request,
        headers: streamed.headers,
        isRedirect: streamed.isRedirect,
        persistentConnection: streamed.persistentConnection,
        reasonPhrase: streamed.reasonPhrase,
      );
    }
    return streamed;
  }
}

void _safeBodyLog(String kind, String body) {
  if (body.isEmpty) {
    debugPrint('🧾 $kind body: <empty>');
    return;
  }
  final lower = body.toLowerCase();
  // HTML/CSS/скрипты — НЕ печатаем вообще
  if (body.trimLeft().startsWith('<') ||
      lower.contains('<!doctype') ||
      lower.contains('<html') ||
      lower.contains('<style') ||
      lower.contains('{') &&
          lower.contains('}') &&
          lower.contains(':') &&
          lower.contains(';') &&
          !lower.contains('{"')) {
    debugPrint('🧾 $kind body: <suppressed html/css ${body.length}b>');
    return;
  }
  final preview = body.length > 300 ? '${body.substring(0, 300)}…' : body;
  debugPrint('🧾 $kind body: $preview');
}
