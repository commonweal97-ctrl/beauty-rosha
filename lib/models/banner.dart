import 'package:beauty_rosha/core/json_utils.dart';
// lib/models/banner.dart
import 'package:beauty_rosha/services/cdn_service.dart';

/// Баннер (главная / профиль).
/// API: GET /api/banners/home, /api/banners/profile.
class BannerItem {
  /// Создаёт [BannerItem].
  BannerItem({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.sortOrder,
    this.linkUrl,
  });

  /// Парсит [BannerItem] из JSON (id, title, image_url, link_url,
  /// sort_order).
  factory BannerItem.fromJson(Map<String, dynamic> json) {
    return BannerItem(
      id: asInt(json['id']) ?? 0,
      title: asString(json['title']) ?? '',
      imageUrl: asString(json['image_url']) ?? '',
      linkUrl: asString(json['link_url']),
      sortOrder: asInt(json['sort_order']) ?? 0,
    );
  }

  /// ID баннера.
  final int id;

  /// Заголовок.
  final String title;

  /// URL картинки (относительный или абсолютный, см. [fullImageUrl]).
  final String imageUrl;

  /// Дедлинк (переход по тапу).
  final String? linkUrl;

  /// Порядок показа.
  final int sortOrder;

  /// Абсолютный URL картинки (CDN, если относительный).
  String get fullImageUrl {
    if (imageUrl.startsWith('http')) return imageUrl;
    return CdnService.imageUrl(imageUrl);
  }
}
