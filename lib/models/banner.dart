import 'package:beauty_rosha/core/json_utils.dart';
// lib/models/banner.dart
import '../services/cdn_service.dart';

class BannerItem {
  final int id;
  final String title;
  final String imageUrl;
  final String? linkUrl;
  final int sortOrder;

  BannerItem({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.linkUrl,
    required this.sortOrder,
  });

  String get fullImageUrl {
    if (imageUrl.startsWith('http')) return imageUrl;
    return CdnService.imageUrl(imageUrl);
  }

  factory BannerItem.fromJson(Map<String, dynamic> json) {
    return BannerItem(
      id: asInt(json['id']) ?? 0,
      title: asString(json['title']) ?? '',
      imageUrl: asString(json['image_url']) ?? '',
      linkUrl: asString(json['link_url']),
      sortOrder: asInt(json['sort_order']) ?? 0,
    );
  }
}
