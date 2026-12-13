// lib/models/mobile_menu_data.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/json_utils.dart';

/// Данные мобильного меню (`GET /api/mobile-menu`): категории + баннеры.
class MobileMenuData {
  /// Создаёт данные меню.
  MobileMenuData({
    required this.categories,
    required this.banners,
    required this.unreadNotifications,
    required this.city,
  });

  /// Парсит из JSON (`categories[]`, `banners[]`, `city`).
  factory MobileMenuData.fromJson(Map<String, dynamic> json) {
    return MobileMenuData(
      categories: (asList<Map<String, dynamic>>(json['categories']) ?? [])
          .map(MenuCategory.fromJson)
          .toList(),
      banners: (asList<Map<String, dynamic>>(json['banners']) ?? [])
          .map(MenuBanner.fromJson)
          .toList(),
      unreadNotifications: asInt(json['unread_notifications']) ?? 0,
      city: asString(json['city']) ?? ApiConfig.defaultCity,
    );
  }

  /// Категории каталога.
  final List<MenuCategory> categories;

  /// Баннеры в меню (featured/medium).
  final List<MenuBanner> banners;

  /// Непрочитанные уведомления.
  final int unreadNotifications;

  /// Город (для заголовка).
  final String city;
}

/// Категория мобильного меню.
class MenuCategory {
  /// Создаёт категорию.
  MenuCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.imageUrl,
    this.iconUrl,
    this.subCount = 0,
  });

  /// Парсит из JSON (`id`, `name`, `slug`, `image_url`, `icon_url`).
  factory MenuCategory.fromJson(Map<String, dynamic> json) {
    return MenuCategory(
      id: asInt(json['id']) ?? 0,
      name: asString(json['name']) ?? '',
      slug: asString(json['slug']) ?? '',
      imageUrl: asString(json['image_url']),
      iconUrl: asString(json['icon_url']),
      subCount: asInt(json['sub_count']) ?? 0,
    );
  }

  /// ID категории.
  final int id;

  /// Название.
  final String name;

  /// Slug (URL).
  final String slug;

  /// Картинка категории (WebP).
  final String? imageUrl;

  /// Иконка категории.
  final String? iconUrl;

  /// Количество подкатегорий.
  final int subCount;
}

/// Баннер мобильного меню (захардкожен в `MobileMenuController`, `?v=N`).
class MenuBanner {
  /// Создаёт баннер.
  MenuBanner({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.linkUrl,
    required this.bannerType,
    required this.sortOrder,
  });

  /// Парсит из JSON (`image_url`, `link_url`, `banner_type`).
  factory MenuBanner.fromJson(Map<String, dynamic> json) {
    return MenuBanner(
      id: asInt(json['id']) ?? 0,
      title: asString(json['title']) ?? '',
      imageUrl: asString(json['image_url']) ?? '',
      linkUrl: asString(json['link_url']) ?? '',
      bannerType:
          asString(json['type']) ?? asString(json['banner_type']) ?? 'medium',
      sortOrder: asInt(json['sort_order']) ?? 0,
    );
  }

  /// ID баннера.
  final int id;

  /// Заголовок (обязателен для medium).
  final String title;

  /// URL картинки (WebP, 16:9 или 1:1).
  final String imageUrl;

  /// Дедлинк.
  final String linkUrl;

  /// Тип (`featured` 16:9, `medium` 1:1).
  final String bannerType;

  /// Порядок сортировки.
  final int sortOrder;
}
