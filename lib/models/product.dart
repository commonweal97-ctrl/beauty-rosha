// lib/models/product.dart
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/services/cdn_service.dart';

class Product {
  Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.price,
    required this.stock,
    this.sku,
    this.salePrice,
    this.cardPrice,
    this.mainImage,
    this.mainImageCard,
    this.mainImageDetail,
    this.mainImageThumb,
    this.mainImageOriginal,
    this.isNew = false,
    this.gallery = const [],
    this.brand,
    this.averageRating = 0,
    this.reviewCount = 0,
    this.attributes,
    this.badge,
    this.badgeColor,
    this.videoUrl,
    this.saleDateFrom,
    this.saleDateTo,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? attributes;
    final attr = json['attributes'];
    if (attr is Map) {
      attributes = Map<String, dynamic>.from(attr);
    } else if (attr is String && attr.isNotEmpty) {
      try {
        final decoded = jsonDecode(attr);
        if (decoded is Map) {
          attributes = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    var gallery = <String>[];
    final gal = json['gallery'];
    if (gal is List) {
      gallery = List<String>.from(gal.map((g) => g.toString()));
    }

    final price = asDouble(json['price']) ?? 0;
    final salePrice = asDouble(json['sale_price']);
    final cardPrice = asDouble(json['card_price']);

    String? videoUrl;
    if (json['video_url'] != null && json['video_url'].toString().isNotEmpty) {
      final raw = json['video_url'].toString();
      videoUrl = raw.startsWith('http') ? raw : '${ApiConfig.baseUrl}/$raw';
    }

    return Product(
      id: asInt(json['id']) ?? 0,
      name: asString(json['name']) ?? '',
      slug: asString(json['slug']) ?? '',
      sku: asString(json['sku']),
      price: price,
      salePrice: salePrice,
      cardPrice: cardPrice,
      stock: asInt(json['stock']) ?? 0,
      mainImage: asString(json['main_image']),
      mainImageCard: asString(json['main_image_card']),
      mainImageDetail: asString(json['main_image_detail']),
      mainImageThumb: asString(json['main_image_thumb']),
      mainImageOriginal: asString(json['main_image_original']),
      isNew: json['is_new'] == true,
      gallery: gallery,
      brand: asString(json['brand']),
      averageRating: asDouble(json['average_rating']) ?? 0,
      reviewCount: asInt(json['review_count']) ?? 0,
      attributes: attributes,
      // Ozon-fix: badge — строка (text), fallback из badges.text (для /api/search).
      badge:
          asString(json['badge']) ??
          (asMap(json['badges'])?['text'])?.toString(),
      badgeColor: (asMap(json['badges'])?['color'])?.toString(),
      videoUrl: videoUrl,
      saleDateFrom: asString(json['sale_date_from']) != null
          ? DateTime.tryParse(asString(json['sale_date_from'])!)
          : null,
      saleDateTo: asString(json['sale_date_to']) != null
          ? DateTime.tryParse(asString(json['sale_date_to'])!)
          : null,
    );
  }
  final int id;
  final String name;
  final String slug;
  final String? sku;
  final double price;
  final double? salePrice;
  final double? cardPrice;
  final int stock;
  final String? mainImage;
  final String? mainImageCard;
  final String? mainImageDetail;
  final String? mainImageThumb;
  final String? mainImageOriginal;
  final bool isNew;
  final List<String> gallery;
  final String? brand;
  final double averageRating;
  final int reviewCount;
  final Map<String, dynamic>? attributes;
  String? badge;
  String? badgeColor;
  final String? videoUrl;
  final DateTime? saleDateFrom;
  final DateTime? saleDateTo;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'sku': sku,
      'price': price,
      'sale_price': salePrice,
      'card_price': cardPrice,
      'stock': stock,
      'main_image': mainImage,
      'main_image_card': mainImageCard,
      'main_image_detail': mainImageDetail,
      'main_image_thumb': mainImageThumb,
      'main_image_original': mainImageOriginal,
      'is_new': isNew,
      'gallery': gallery,
      'brand': brand,
      'average_rating': averageRating,
      'review_count': reviewCount,
      'attributes': attributes,
      'badge': badge,
      'video_url': videoUrl,
      'sale_date_from': saleDateFrom?.toIso8601String(),
      'sale_date_to': saleDateTo?.toIso8601String(),
    };
  }

  bool get hasSale => salePrice != null && salePrice! > 0 && salePrice! < price;
  bool get inStock => stock > 0;
  bool get hasVideo => videoUrl != null && videoUrl!.isNotEmpty;

  // 🔥 Есть ли действующая акция со сроком
  bool get hasActiveSaleDate =>
      hasSale && saleDateTo != null && saleDateTo!.isAfter(DateTime.now());
  DateTime? get saleEndDate => saleDateTo;

  // 🔥 ВИДЕО ДЛЯ ВОСПРОИЗВЕДЕНИЯ — всегда основной домен
  String? get videoUrlForPlayback {
    if (videoUrl == null) return null;
    return videoUrl!.replaceFirst(ApiConfig.cdnUrl, ApiConfig.baseUrl);
  }

  double get effectivePrice {
    if (hasSale) return salePrice!;
    if (cardPrice != null && cardPrice! < price) return cardPrice!;
    return price;
  }

  int get salePercent {
    if (!hasSale) return 0;
    return ((1 - salePrice! / price) * 100).round();
  }

  List<String> get allImages {
    final images = <String>[];
    if (mainImage != null && mainImage!.isNotEmpty) images.add(mainImage!);
    for (final img in gallery) {
      if (img != mainImage) images.add(img);
    }
    return images;
  }

  // 🔥 Возвращает URL с CDN для быстрой загрузки из любого региона
  String get imageUrl {
    if (mainImage != null && mainImage!.isNotEmpty) {
      return CdnService.imageUrl(mainImage);
    }
    return '';
  }

  /// URL картинки для карточки каталога (~11 KB вместо 72 KB).
  /// Fallback на main_image, если сервер не отдал отдельный размер.
  String get imageUrlCard {
    final src = mainImageCard ?? mainImage;
    if (src != null && src.isNotEmpty) {
      return CdnService.imageUrl(src);
    }
    return '';
  }

  /// URL картинки для детального экрана (~28 KB).
  String get imageUrlDetail {
    final src = mainImageDetail ?? mainImage;
    if (src != null && src.isNotEmpty) {
      return CdnService.imageUrl(src);
    }
    return '';
  }

  /// URL картинки для превью — заказы, отзывы, cross-sells (~3 KB).
  String get imageUrlThumb {
    final src = mainImageThumb ?? mainImage;
    if (src != null && src.isNotEmpty) {
      return CdnService.imageUrl(src);
    }
    return '';
  }

  /// URL оригинала — full-screen viewer.
  String get imageUrlOriginal {
    final src = mainImageOriginal ?? mainImage;
    if (src != null && src.isNotEmpty) {
      return CdnService.imageUrl(src);
    }
    return '';
  }

  // 🔥 Возвращает все изображения с CDN
  List<String> get allImagesCdn {
    return allImages.map(CdnService.imageUrl).toList();
  }
}
