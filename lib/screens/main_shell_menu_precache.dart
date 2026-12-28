// lib/screens/main_shell_menu_precache.dart
import 'package:beauty_rosha/core/app_cache_manager.dart';
import 'package:beauty_rosha/providers/menu_provider.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/services/image_memory_cache.dart';
import 'package:beauty_rosha/services/mobile_menu_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Предзагрузка иконок категорий и баннеров (при старте приложения).
void precacheMainMenuIcons(BuildContext context) {
  Future<void>.delayed(const Duration(milliseconds: 100), () async {
    if (!context.mounted) return;
    try {
      final menu = context.read<MenuProvider>();
      final categories = menu.data?.categories ?? [];
      final cacheManager = AppCacheManager.instance;

      // 1. Загружаем иконки (диск + RAM + ImageCache)
      final iconFutures = <Future<void>>[];
      for (final cat in categories) {
        final url = cat.iconUrl ?? cat.imageUrl ?? '';
        if (url.isEmpty) continue;
        final fullUrl = CdnService.imageUrl(url);
        iconFutures.add(() async {
          try {
            final file = await cacheManager.getSingleFile(fullUrl);
            final bytes = await file.readAsBytes();
            ImageMemoryCache().put(fullUrl, bytes);
            if (context.mounted) {
              await precacheImage(NetworkImage(fullUrl), context);
            }
          } on Exception catch (_) {}
        }());
      }
      await Future.wait(iconFutures);

      // 2. Загружаем баннеры (диск + RAM + ImageCache)
      final bannersData = await MobileMenuService.getMenuData();
      final banners = bannersData.banners;
      final bannerFutures = <Future<void>>[];
      for (final banner in banners) {
        final url = banner.imageUrl;
        if (url.isEmpty) continue;
        final fullUrl = CdnService.imageUrl(url);
        bannerFutures.add(() async {
          try {
            final file = await cacheManager.getSingleFile(fullUrl);
            final bytes = await file.readAsBytes();
            ImageMemoryCache().put(fullUrl, bytes);
            if (context.mounted) {
              await precacheImage(NetworkImage(fullUrl), context);
            }
          } on Exception catch (_) {}
        }());
      }
      await Future.wait(bannerFutures);

      // Обновляем баннеры в MenuProvider (чтобы loadBanners не вызывался)
      menu
        ..setBanners(banners)
        // 3. Меню готово
        ..setMenuReady(value: true);
    } on Exception catch (_) {}
  });
}
