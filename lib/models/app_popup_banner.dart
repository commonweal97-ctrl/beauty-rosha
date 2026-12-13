// lib/models/app_popup_banner.dart
import 'package:beauty_rosha/services/cdn_service.dart';

/// Pop-up баннер приложения (bottom-sheet на старте).
/// API: GET /api/banners/app-popup → BannerService::getAppPopupBanners().
class AppPopupBanner {
  /// Создаёт [AppPopupBanner] (все поля из API /api/banners/app-popup).
  AppPopupBanner({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.sortOrder,
    this.subtitle,
    this.linkUrl,
    this.ctaText,
    this.dateEnd,
  });

  /// Парсит [AppPopupBanner] из JSON ответа API (поля: id, title,
  /// subtitle, image_url, link_url, cta_text, sort_order, date_end).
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

  /// ID баннера (уникальный, для SharedPreferences shown_popup_ids).
  final int id;

  /// Заголовок баннера.
  final String title;

  /// Подзаголовок (описание).
  final String? subtitle;

  /// URL картинки (относительный или абсолютный, см. [fullImageUrl]).
  final String imageUrl;

  /// Дедлинк CTA-кнопки (/promotions, /catalog, внешний URL).
  final String? linkUrl;

  /// Текст CTA-кнопки (напр. «Потратить»).
  final String? ctaText;

  /// Порядок показа (очередь, drag-n-drop в админке).
  final int sortOrder;

  /// Дата окончания показа (ISO 8601), null = бессрочно.
  final String? dateEnd;

  /// Абсолютный URL картинки (CDN, если относительный).
  String get fullImageUrl {
    if (imageUrl.startsWith('http')) return imageUrl;
    return CdnService.imageUrl(imageUrl);
  }
}
