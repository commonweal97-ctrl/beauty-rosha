// lib/services/api/api_service_lifecycle.dart
part of '../api_service.dart';

Future<Result<Map<String, dynamic>>> _appInitImpl({
  bool forceRefresh = false,
}) async {
  // 1. Сначала — кэш (если не forceRefresh)
  if (!forceRefresh) {
    final cached = await AppInitCache.load();
    if (cached != null) {
      return Result.success(cached);
    }
  }

  // 2. Идём в сеть
  final result = await ApiService.get('/api/app/init', forceRefresh: true);

  // 3. Сохраняем в кэш при успехе
  result.onSuccess((response) {
    AppInitCache.save(response);

    // 🔥 Предзагрузка иконок категорий (в фоне, без блокировки UI)
    _precacheCategoryIcons(response);
  });

  return result;
}

/// 🔥 Предзагрузка иконок категорий (для мгновенного открытия меню).
/// Вызывается после успешного appInit, грузит иконки в фоновом режиме.
void _precacheCategoryIcons(Map<String, dynamic> response) {
  Future<void>.delayed(const Duration(seconds: 1), () async {
    try {
      final data = response['data'];
      if (data is! Map) return;
      final menu = data['menu'];
      if (menu is! List) return;

      final cacheManager = AppCacheManager.instance;
      for (final item in menu) {
        if (item is! Map) continue;
        final iconUrl = item['icon_url'] ?? item['image_url'] ?? '';
        if (iconUrl is String && iconUrl.isNotEmpty) {
          unawaited(
            cacheManager
                .downloadFile(iconUrl)
                .then<void>((_) {})
                .catchError((_) {}),
          );
        }
      }
    } on Exception catch (_) {}
  });
}

/// Очищает сессию (cookies + кэш + SharedPreferences).
Future<void> _clearSessionImpl() async {
  ApiSession.reset();
  ApiService._client.close();
  ApiService._client = LoggingHttpClient();
  ApiService.clearCache();

  /// 🔥 Сбрасываем флаг доступности — иначе следующий health-check
  /// может показать ложный баннер, пока не пройдёт первая проверка.
  ApiHealth.resetAvailability();

  ApiService.stopHealthCheck();

  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('saved_cookies');
  await prefs.remove('remember_token');
  await prefs.remove('isLoggedIn');
  await prefs.remove('userId');
  await prefs.remove('userName');
  await prefs.remove('userPhone');
  await prefs.remove('userEmail');
  await prefs.remove('fcm_token');
  await prefs.remove('cached_qr_card');

  ApiService.startHealthCheck();
}
