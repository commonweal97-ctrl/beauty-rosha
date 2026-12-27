import 'dart:async';
import 'dart:io';

import 'package:beauty_rosha/core/api_error.dart';
import 'package:http/http.dart' as http;

/// Маппинг исключений HTTP/сети в [ApiError] + определение блокирующих ошибок.
class ApiErrorMapper {
  /// Блокирующая ли ошибка (нет сети/DNS/refused — показывать офлайн-экран).
  static bool isBlockingError(Object error) {
    if (error is SocketException) {
      final message = error.message.toLowerCase();
      return message.contains('connection refused') ||
          message.contains('connection reset') ||
          message.contains('network is unreachable') ||
          message.contains('network unreachable') ||
          message.contains('host is down') ||
          message.contains('no route to host') ||
          message.contains('dns') ||
          message.contains('name or service not known') ||
          message.contains('address') ||
          message.contains('socket');
    }
    if (error is TimeoutException) return true;
    if (error is http.ClientException) {
      final message = error.message.toLowerCase();
      return message.contains('connection') ||
          message.contains('network') ||
          message.contains('dns') ||
          message.contains('timeout') ||
          message.contains('address') ||
          message.contains('socket');
    }
    return false;
  }

  /// Преобразовать исключение в [ApiError].
  static ApiError mapException(Object e, StackTrace st, String path) {
    if (e is TimeoutException) {
      return TimeoutError('Timeout on $path', cause: e, stackTrace: st);
    }
    if (e is SocketException) {
      return NetworkError(
        'Socket error on $path: ${e.message}',
        isBlocking: isBlockingError(e),
        cause: e,
        stackTrace: st,
      );
    }
    if (e is http.ClientException) {
      return NetworkError(
        'Client error on $path: ${e.message}',
        isBlocking: isBlockingError(e),
        cause: e,
        stackTrace: st,
      );
    }
    if (e is ParseError || e is BusinessError || e is ServerError) {
      return e as ApiError;
    }
    return UnknownError('Unexpected on $path: $e', cause: e, stackTrace: st);
  }
}
