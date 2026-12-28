// lib/services/api_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/core/app_cache_manager.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api/api_error_mapper.dart';
import 'package:beauty_rosha/services/api/api_health.dart';
import 'package:beauty_rosha/services/api/api_session.dart';
import 'package:beauty_rosha/services/api/cached_response.dart';
import 'package:beauty_rosha/services/api/logging_http_client.dart';
import 'package:beauty_rosha/services/app_init_cache.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

part 'api/api_service_lifecycle.dart';
part 'api/api_service_request.dart';
part 'api/api_service_uploads.dart';

/// HTTP-клиент приложения: `get`/`post`/`upload` с retry, таймаутом,
/// кэшем GET и cookies. Все методы возвращают [Result].
class ApiService {
  ApiService._();

  /// Базовый URL API (см. ApiConfig).
  static const String baseUrl = ApiConfig.baseUrl;

  /// IP-адрес API (резервный хост).
  static const String baseUrlIp = 'https://185.19.206.67';

  static const Duration _requestTimeout = Duration(seconds: 20);
  static const Duration _uploadTimeout = Duration(seconds: 30);
  static const Duration _uploadMultipleTimeout = Duration(seconds: 60);
  static const int _maxRetries = 1;

  static const Duration _cacheDuration = Duration(seconds: 60);
  static const String _logTag = 'ApiService';

  /// 🔥 Интервал health-check: 60 сек когда всё ок, 5 сек когда упало.

  static http.Client _client = LoggingHttpClient();

  /// Подмена HTTP-клиента для unit-тестов (MockClient).
  /// В проде не вызывается — только в тестах.
  @visibleForTesting
  static http.Client get client => _client;
  static set client(http.Client client) => _client = client;

  /// Сброс клиента к дефолтному (тесты: tearDown после setClient(MockClient)).
  static void resetClient() => _client = LoggingHttpClient();

  /// 🔥 Глобальный rate-limiter: не больше N параллельных запросов.

  static final Map<String, CachedResponse> _cache = {};

  /// Доступен ли API (по health-check).
  static bool get isAvailable => ApiHealth.isAvailable;

  /// 🔥 Порог: показываем баннер только после N подряд неудач health-check.

  /// Подписка на изменение доступности API.
  /// Подписка на изменение доступности API.
  static void addAvailabilityListener(
    void Function({required bool isAvailable, required bool isBlocking})
    listener,
  ) {
    ApiHealth.addListener(listener);
  }

  /// Отписка от изменения доступности.
  static void removeAvailabilityListener(
    void Function({required bool isAvailable, required bool isBlocking})
    listener,
  ) {
    ApiHealth.removeListener(listener);
  }

  // ============================================================
  //  CACHE
  // ============================================================

  /// Очищает кэш GET-ответов.
  static void clearCache() => _cache.clear();

  /// Инвалидирует кэш по URL или префиксу.
  static void invalidateCache({String? url, String? prefix}) {
    if (url != null) _cache.remove(url);
    if (prefix != null) {
      _cache.removeWhere((key, _) => key.startsWith(prefix));
    }
  }

  /// Текущие cookies (сессия).
  static String? get cookies => ApiSession.cookies;

  // ============================================================
  //  INIT
  // ============================================================

  /// Инициализация сервиса (загрузка cookies).
  static Future<void> init() async {
    await loadCookies();
    startHealthCheck();
  }

  /// Загружает cookies (делегат в [ApiSession.load]).
  static Future<void> loadCookies() => ApiSession.load();

  /// Сброс кэша загрузки cookies (делегат в [ApiSession.reset]).
  static void resetCookiesLoading() => ApiSession.reset();

  /// Заголовки запроса (делегат в [ApiSession.headers]).
  static Map<String, String> get _headers => ApiSession.headers;

  /// Устанавливает cookie (делегат в [ApiSession.setCookie]).
  static Future<void> setCookie(String cookie) => ApiSession.setCookie(cookie);

  // ============================================================
  //  HEALTH CHECK — адаптивный
  // ============================================================

  /// Проверяет доступность API (health-check).
  /// Проверить доступность API (делегат в [ApiHealth.check]).
  static Future<bool> checkApiAvailability() async {
    ApiHealth.configure(
      client: _client,
      baseUrl: baseUrl,
      headersFn: () => _headers,
    );
    return ApiHealth.check();
  }

  /// Запуск периодического health-check.
  static void startHealthCheck() {
    ApiHealth.configure(
      client: _client,
      baseUrl: baseUrl,
      headersFn: () => _headers,
    );
    ApiHealth.start();
  }

  /// Остановка health-check.
  static void stopHealthCheck() {
    ApiHealth.stop();
  }

  // ============================================================
  //  ERROR MAPPING
  // ============================================================

  /// Является ли ошибка блокирующей (offline/timeout).
  /// Делегат в [ApiErrorMapper.isBlockingError] (публичный API).
  static bool isBlockingError(Object error) =>
      ApiErrorMapper.isBlockingError(error);

  // ============================================================
  //  PUBLIC API
  // ============================================================

  /// GET с retry, таймаутом и кэшем (60с). Возвращает [Result].
  static Future<Result<Map<String, dynamic>>> get(
    String path, {
    bool forceRefresh = false,
    Map<String, dynamic>? queryParams,
    Duration? timeout,
  }) async {
    final cacheKey = _buildCacheKey(path, queryParams);
    final isTimeSensitive = path.contains('/api/bonus/expiring');
    if (!forceRefresh && !isTimeSensitive && _cache.containsKey(cacheKey)) {
      final cached = _cache[cacheKey]!;
      if (!cached.isExpired) {
        return Result.success(cached.data);
      }
    }

    final result = await _requestImpl(
      method: 'GET',
      path: path,
      queryParams: queryParams,
      timeout: timeout,
    );

    if (result.isSuccess && !forceRefresh && !isTimeSensitive) {
      _cache[cacheKey] = CachedResponse(
        result.valueOrNull!,
        ttl: _cacheDuration,
      );
    }

    return result;
  }

  /// POST с retry, таймаутом (без кэша). Возвращает [Result].
  static Future<Result<Map<String, dynamic>>> post(
    String path,
    Map<String, dynamic> body, {
    Duration? timeout,
    bool retry = true,
  }) {
    return _requestImpl(
      method: 'POST',
      path: path,
      body: body,
      timeout: timeout,
      retry: retry,
    );
  }

  static String _buildCacheKey(String path, Map<String, dynamic>? params) {
    if (params == null || params.isEmpty) return path;
    final sorted = params.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final qs = sorted
        .map(
          (e) =>
              '${Uri.encodeComponent(e.key)}='
              '${Uri.encodeComponent(e.value.toString())}',
        )
        .join('&');
    return '$path?$qs';
  }

  // ============================================================
  //  UPLOAD
  // ============================================================

  /// Загрузка одного файла (multipart, таймаут 30с).
  static Future<Result<Map<String, dynamic>>> uploadFile(
    String path, {
    required String filePath,
    required String fileName,
    String fieldName = 'file',
    Map<String, String>? additionalFields,
  }) => _uploadFileImpl(
    path,
    filePath: filePath,
    fileName: fileName,
    fieldName: fieldName,
    additionalFields: additionalFields,
  );

  /// Загрузка нескольких файлов (multipart, таймаут 60с).
  static Future<Result<Map<String, dynamic>>> uploadMultipleFiles(
    String path, {
    required List<String> filePaths,
    String fieldName = 'photos[]',
    Map<String, String>? additionalFields,
    String? videoPath,
  }) => _uploadMultipleFilesImpl(
    path,
    filePaths: filePaths,
    fieldName: fieldName,
    additionalFields: additionalFields,
    videoPath: videoPath,
  );

  // ============================================================
  //  SESSION
  // ============================================================

  /// Очищает сессию (cookies + кэш + SharedPreferences).
  static Future<void> clearSession() => _clearSessionImpl();

  // ============================================================
  //  CONVENIENCE ENDPOINTS
  // ============================================================

  /// appInit с файловым кэшем (TTL 4ч).
  /// Первый запрос — сеть, повторные — из файла.
  /// forceRefresh: принудительно идём в сеть и обновляем кэш.
  static Future<Result<Map<String, dynamic>>> appInit({
    bool forceRefresh = false,
  }) => _appInitImpl(forceRefresh: forceRefresh);

  /// Проверка пользователя (`/api/auth/check-user`).
  static Future<Result<Map<String, dynamic>>> checkUser(
    String identifier,
    String type,
  ) => post('/api/auth/check', {'identifier': identifier, 'type': type});

  /// Существует ли пользователь (упрощённая проверка).
  static Future<Result<Map<String, dynamic>>> checkUserExists(
    String identifier,
    String type,
  ) => post('/api/auth/check-user', {'identifier': identifier, 'type': type});

  /// Отправка OTP (`/api/auth/send-otp`).
  static Future<Result<Map<String, dynamic>>> sendOtp(
    int userId, {
    String? email,
  }) {
    final body = <String, dynamic>{'user_id': userId};
    if (email != null && email.isNotEmpty) body['email'] = email;
    return post('/api/auth/send-otp', body);
  }

  /// Проверка OTP (`/api/auth/verify-otp`).
  static Future<Result<Map<String, dynamic>>> verifyOtp(
    int userId,
    String code,
  ) => post('/api/auth/verify-otp', {
    'user_id': userId,
    'otp_code': code,
    'remember': true,
  });

  /// Регистрация пользователя (`/api/auth/register`).
  static Future<Result<Map<String, dynamic>>> register({
    required String phone,
    required String email,
    required String firstName,
    required String lastName,
    bool subscribe = true,
    bool termsAccepted = false,
  }) => post('/api/auth/register', {
    'phone': phone,
    'email': email,
    'first_name': firstName,
    'last_name': lastName,
    'role': 'client',
    'subscribe': subscribe,
    'terms_accepted': termsAccepted,
  });

  /// Проверка PIN (`/api/auth/verify-pin`).
  static Future<Result<Map<String, dynamic>>> verifyPin(
    int userId,
    String pin,
  ) => post('/api/security/verify-pin', {'user_id': userId, 'pin_code': pin});

  /// Статус безопасности (PIN/биометрия).
  static Future<Result<Map<String, dynamic>>> getSecurityStatus() =>
      get('/api/security/status', forceRefresh: true);

  /// Выход (`/api/auth/logout`).
  static Future<Result<Map<String, dynamic>>> logout() async {
    final result = await post('/api/auth/logout', {});
    await clearSession();
    return result;
  }

  /// Проверка сессии (`/api/auth/check`).
  static Future<Result<Map<String, dynamic>>> checkSession() =>
      get('/api/auth/check', forceRefresh: true);

  /// Добавить/убрать бренд из избранного (toggle).
  static Future<Result<Map<String, dynamic>>> toggleFavoriteBrand(
    int brandId,
  ) => post('/api/favorite-brands/toggle', {'brand_id': brandId});

  /// Проверить, в избранном ли бренд.
  static Future<Result<Map<String, dynamic>>> checkFavoriteBrand(int brandId) =>
      get('/api/favorite-brands/check', queryParams: {'brand_id': brandId});

  /// Пакетная проверка избранных брендов.
  static Future<Result<Map<String, dynamic>>> checkFavoriteBrandsBatch(
    List<int> brandIds,
  ) => post('/api/favorite-brands/check-batch', {'brand_ids': brandIds});

  /// Список избранных брендов (с пагинацией).
  static Future<Result<Map<String, dynamic>>> getFavoriteBrands({
    int page = 1,
    int limit = 20,
  }) => get(
    '/api/favorite-brands/items',
    queryParams: {'page': page, 'limit': limit},
  );

  /// Количество избранных брендов.
  static Future<int> getFavoriteBrandsCount() async {
    final result = await get('/api/favorite-brands/count');
    if (result.isSuccess) {
      return ((result.valueOrNull?['data'] as Map<String, dynamic>?)?['count']
              as int?) ??
          0;
    }
    return 0;
  }

  /// Запрос звонка для верификации (`/api/auth/call-verification`).
  static Future<Result<Map<String, dynamic>>> callVerification(String phone) =>
      post('/api/auth/call-verification', {'phone': phone});

  /// Проверка верификации по звонку.
  static Future<Result<Map<String, dynamic>>> checkCallVerification(
    String phone,
  ) => get(
    '/api/auth/check-call-verification',
    queryParams: {'phone': phone},
    forceRefresh: true,
  );
}

/// 🧾 Тело лога: HTML/CSS полностью глушим, JSON — короткий превью.
