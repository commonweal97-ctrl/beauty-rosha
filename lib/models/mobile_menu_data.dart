// lib/models/mobile_menu_data.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/json_utils.dart';

class MobileMenuData {
  MobileMenuData({
    required this.categories,
    required this.banners,
    required this.unreadNotifications,
    required this.city,
  });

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
  final List<MenuCategory> categories;
  final List<MenuBanner> banners;
  final int unreadNotifications;
  final String city;
}

class MenuCategory {
  MenuCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.imageUrl,
    this.iconUrl,
    this.subCount = 0,
  });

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
  final int id;
  final String name;
  final String slug;
  final String? imageUrl;
  final String? iconUrl;
  final int subCount;
}

class MenuBanner {
  MenuBanner({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.linkUrl,
    required this.bannerType,
    required this.sortOrder,
  });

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
  final int id;
  final String title;
  final String imageUrl;
  final String linkUrl;
  final String bannerType;
  final int sortOrder;
}
