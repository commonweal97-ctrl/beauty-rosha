import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Единый кэш-менеджер изображений (P0-8: No space left в libCachedImageData).
///
/// `DefaultCacheManager()` без лимита → диск рос бесконечно (iOS:
/// `No space left on device`). Здесь — фиксированные лимиты:
/// 200 файлов + 14 дней (flutter_cache_manager 3.4.5: только
/// `maxNrOfCacheObjects`/`stalePeriod`, `maxDiskCacheBytes` нет).
/// Singleton: один экземпляр на приложение (правило 100 — единая точка).
class AppCacheManager {
  AppCacheManager._();

  /// Единственный экземпляр (singleton).
  static final CacheManager instance = CacheManager(
    Config(
      'beautyRoshaImages',
      maxNrOfCacheObjects: 200,
      stalePeriod: const Duration(days: 14),
    ),
  );
}
