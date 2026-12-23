// lib/providers/menu_provider.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_cache_manager.dart';
import 'package:beauty_rosha/models/mobile_menu_data.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/services/image_memory_cache.dart';
import 'package:beauty_rosha/services/mobile_menu_service.dart';
import 'package:material_ui/material_ui.dart';

/// Провайдер мобильного меню: открытие, данные, preload иконок.
class MenuProvider extends ChangeNotifier {
  bool _isOpen = false;
  bool _isLoading = false;
  bool _isIconsPreloading = false;
  bool _isMenuReady = false;
  MobileMenuData? _data;

  /// Колбэк: открыть уведомления.
  VoidCallback? onOpenNotifications;

  /// Колбэк: открыть профиль.
  VoidCallback? onOpenProfile;

  /// Колбэк: открыть корзину.
  VoidCallback? onOpenCart;

  /// Колбэк: на главную.
  VoidCallback? onGoHome;

  /// Меню открыто.
  bool get isOpen => _isOpen;

  /// Загрузка меню.
  bool get isLoading => _isLoading;

  /// Preload иконок.
  bool get isIconsPreloading => _isIconsPreloading;

  /// Меню готово (данные).
  bool get isMenuReady => _isMenuReady;

  /// Установить готовность меню.
  void setMenuReady({required bool value}) {
    if (_isMenuReady != value) {
      _isMenuReady = value;
      notifyListeners();
    }
  }

  /// Данные меню (null — не загружено).
  MobileMenuData? get data => _data;

  /// Установить preload иконок.
  void setIconsPreloading({required bool value}) {
    if (_isIconsPreloading != value) {
      _isIconsPreloading = value;
      notifyListeners();
    }
  }

  /// Установить данные из init.
  void setFromInit(List<Map<String, dynamic>> menuData) {
    _data = MobileMenuData(
      categories: menuData.map(MenuCategory.fromJson).toList(),
      banners: _data?.banners ?? [],
      unreadNotifications: _data?.unreadNotifications ?? 0,
      city: _data?.city ?? ApiConfig.defaultCity,
    );
    notifyListeners();
  }

  /// Переключить открытие меню.
  void toggle() {
    if (_isOpen) {
      _isOpen = false;
      notifyListeners();
    } else {
      _open();
    }
  }

  /// Закрыть меню.
  void close() {
    _isOpen = false;
    notifyListeners();
  }

  /// Загрузить меню (данные + preload).
  Future<void> loadMenu() async {
    _isLoading = true;
    notifyListeners();

    // MobileMenuService.getMenuData() не бросает — при ошибке вернёт
    // пустую модель и залогирует причину.
    _data = await MobileMenuService.getMenuData();

    _isLoading = false;
    notifyListeners();
  }

  /// 🔥 Загрузка только баннеров (без isLoading — в фоне)
  Future<void> loadBanners() async {
    try {
      // 🔥 Не перезагружаем, если баннеры уже есть
      if (_data != null && _data!.banners.isNotEmpty) {
        return;
      }
      final newData = await MobileMenuService.getMenuData();
      if (newData.banners.isNotEmpty) {
        _data = MobileMenuData(
          categories: _data?.categories ?? newData.categories,
          banners: newData.banners,
          unreadNotifications: _data?.unreadNotifications ?? 0,
          city: _data?.city ?? ApiConfig.defaultCity,
        );
        notifyListeners();

        // 🔥 Предзагрузка баннеров в RAM (после загрузки)
        for (final banner in newData.banners) {
          final url = banner.imageUrl;
          if (url.isEmpty) continue;
          try {
            // 🔥 Кэшируем .avif (как ищет ImageLoader)
            final fullUrl = CdnService.imageUrl(
              url,
            ); // WebP (быстрее декодируется)
            final file = await AppCacheManager.instance.getSingleFile(fullUrl);
            final bytes = await file.readAsBytes();
            ImageMemoryCache().put(fullUrl, bytes);
          } on Exception catch (_) {
            // ignore: empty_catches — кэш не критичен
          }
        }
      }
    } on Exception catch (_) {
      // ignore: empty_catches — preload не критичен
    }
  }

  /// 🔥 Устанавливает баннеры (без isLoading — в фоне)
  void setBanners(List<MenuBanner> banners) {
    if (banners.isEmpty) return;
    if (_data != null) {
      _data = MobileMenuData(
        categories: _data!.categories,
        banners: banners,
        unreadNotifications: _data!.unreadNotifications,
        city: _data!.city,
      );
      notifyListeners();
    }
  }

  Future<void> _open() async {
    _isLoading = true;
    _isOpen = true;
    notifyListeners();

    _data = await MobileMenuService.getMenuData();

    _isLoading = false;
    notifyListeners();
  }
}
