// lib/models/app_popup_banner.dart
import '../services/cdn_service.dart';

/// Pop-up баннер приложения (bottom-sheet на старте).
/// API: GET /api/banners/app-popup → BannerService::getAppPopupBanners().
class AppPopupBanner {
  final int id;
  final String title;
  final String? subtitle;
  final String imageUrl;
  final String? linkUrl;
  final String? ctaText;
  final int sortOrder;
  final String? dateEnd;

  AppPopupBanner({
    required this.id,
    required this.title,
    this.subtitle,
    required this.imageUrl,
    this.linkUrl,
    this.ctaText,
    required this.sortOrder,
    this.dateEnd,
  });

  String get fullImageUrl {
    if (imageUrl.startsWith('http')) return imageUrl;
    return CdnService.imageUrl(imageUrl);
  }

  factory AppPopupBanner.fromJson(Map<String, dynamic> json) {
    return AppPopupBanner(
      id: (json['id'] is num) ? (json['id'] as num).toInt() : 0,
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      imageUrl: json['image_url'] as String? ?? '',
      linkUrl: json['link_url'] as String?,
      ctaText: json['cta_text'] as String?,
      sortOrder: (json['sort_order'] is num)
          ? (json['sort_order'] as num).toInt()
          : 0,
      dateEnd: json['date_end'] as String?,
    );
  }
}
