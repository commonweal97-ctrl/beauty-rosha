// lib/services/api/api_service_request.dart
part of '../api_service.dart';

Future<Result<Map<String, dynamic>>> _requestImpl({
  required String method,
  required String path,
  Map<String, dynamic>? body,
  Map<String, dynamic>? queryParams,
  Duration? timeout,
  bool retry = true,
}) async {
  // cookies не должны блокировать запрос (F-2, правило 67):
  // loadCookies вызывается в AppInit/main один раз; здесь — только используем.
  var fullPath = path;
  if (queryParams != null && queryParams.isNotEmpty) {
    final filtered = queryParams.entries
        .where((e) => e.value != null)
        .map(
          (e) =>
              '${Uri.encodeComponent(e.key)}='
              '${Uri.encodeComponent(e.value.toString())}',
        )
        .join('&');
    if (filtered.isNotEmpty) {
      fullPath = '$path${path.contains('?') ? '&' : '?'}$filtered';
    }
  }

  final uri = Uri.parse('${ApiService.baseUrl}$fullPath');
  final requestTimeout = timeout ?? ApiService._requestTimeout;
  final maxAttempts = retry ? ApiService._maxRetries + 1 : 1;

  ApiError? lastError;

  for (var attempt = 0; attempt < maxAttempts; attempt++) {
    try {
      http.Response response;

      if (method == 'GET') {
        response = await ApiService._client
            .get(uri, headers: ApiService._headers)
            .timeout(requestTimeout);
      } else if (method == 'POST') {
        response = await ApiService._client
            .post(
              uri,
              headers: ApiService._headers,
              body: jsonEncode(body ?? {}),
            )
            .timeout(requestTimeout);
      } else {
        throw ArgumentError('Unsupported method: $method');
      }

      ApiSession.save(response);

      if (method == 'POST' &&
          (path.contains('/cart/') ||
              path.contains('/orders/') ||
              path.contains('/wishlist/'))) {
        ApiService.invalidateCache(prefix: '/api/cart/');
        ApiService.invalidateCache(prefix: '/api/orders/');
        ApiService.invalidateCache(prefix: '/api/wishlist/');
      }

      if (response.body.isEmpty) {
        lastError = ParseError(
          'Empty response body from $path (status ${response.statusCode})',
        );
        if (lastError.isRetryable && attempt < maxAttempts - 1) {
          await _backoff(attempt);
          continue;
        }
        return Result.failure(lastError);
      }

      if (response.statusCode == 429) {
        final retryAfterHeader = response.headers['retry-after'];
        final delay = _rateLimitBackoff(attempt, retryAfterHeader);

        lastError = ServerError('Rate limited (429) on $path', statusCode: 429);

        if (attempt < maxAttempts - 1) {
          AppLogger.warning(
            ApiService._logTag,
            '429 on $path, retrying in ${delay.inMilliseconds}ms '
            '(attempt ${attempt + 1}/$maxAttempts)',
          );
          await Future<void>.delayed(delay);
          continue;
        }

        AppLogger.warning(
          ApiService._logTag,
          '429 on $path, exhausted retries ($maxAttempts)',
        );
        return Result.failure(lastError);
      }

      if (response.statusCode >= 500) {
        lastError = ServerError(
          'Server error ${response.statusCode} on $path',
          statusCode: response.statusCode,
        );
        if (attempt < maxAttempts - 1) {
          await _backoff(attempt);
          continue;
        }
        return Result.failure(lastError);
      }

      Map<String, dynamic> decoded;
      try {
        final raw = jsonDecode(response.body);
        if (raw is! Map<String, dynamic>) {
          return Result.failure(
            ParseError(
              'Expected JSON object, got ${raw.runtimeType} from $path',
            ),
          );
        }
        decoded = raw;
      } on FormatException catch (e, st) {
        return Result.failure(
          ParseError('Invalid JSON from $path: $e', cause: e, stackTrace: st),
        );
      }

      if (decoded['success'] == false) {
        return Result.failure(
          BusinessError(
            (decoded['message'] as String?) ?? 'Request failed',
            payload: decoded,
          ),
        );
      }

      return Result.success(decoded);
    } on Exception catch (e, st) {
      final mapped = ApiErrorMapper.mapException(e, st, path);
      lastError = mapped;

      AppLogger.warning(
        ApiService._logTag,
        '$method $path attempt ${attempt + 1}',
        e,
      );

      if (mapped.isRetryable && attempt < maxAttempts - 1) {
        await _backoff(attempt);
        continue;
      }

      AppLogger.error(
        ApiService._logTag,
        '$method $path failed permanently',
        e,
        st,
      );
      return Result.failure(mapped);
    }
  }

  return Result.failure(
    lastError ?? UnknownError('Exhausted retries on $path'),
  );
}

/// 🔥 Экспоненциальный backoff с ограничением сверху.
/// 500ms → 1s → 2s → 4s, максимум 10s.
Future<void> _backoff(int attempt) async {
  final ms = (500 * (1 << attempt)).clamp(500, 10000);
  await Future<void>.delayed(Duration(milliseconds: ms));
}

/// 🔥 Backoff для 429: если есть Retry-After — уважаем его,
/// иначе экспоненциальный 1s → 2s → 4s → 8s (максимум 10s).
Duration _rateLimitBackoff(int attempt, String? retryAfterHeader) {
  if (retryAfterHeader != null) {
    final seconds = int.tryParse(retryAfterHeader.trim());
    if (seconds != null && seconds > 0) {
      return Duration(seconds: seconds.clamp(1, 10));
    }
  }
  final ms = (1000 * (1 << attempt)).clamp(1000, 10000);
  return Duration(milliseconds: ms);
}
