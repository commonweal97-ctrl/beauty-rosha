// lib/models/product.dart
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/product_price_display.dart';
import 'package:beauty_rosha/models/product_badge.dart';
import 'package:beauty_rosha/services/cdn_service.dart';

/// Товар в списке (каталог, рекомендации, поиск).
/// Поля цен/скидок, изображения, бейджи, акции.
class Product {
  /// Создаёт товар.
  Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.price,
    required this.stock,
    this.sku,
    this.salePrice,
    this.cardPrice,
    this.priceDisplay,
    this.discountPercent,
    this.mainImage,
    this.mainImageCard,
    this.mainImageDetail,
    this.mainImageThumb,
    this.mainImageOriginal,
    this.isNew = false,
    this.gallery = const [],
    this.brand,
    this.isOriginal = false,
    this.averageRating = 0,
    this.reviewCount = 0,
    this.attributes,
    this.badge,
    this.videoUrl,
    this.saleDateFrom,
    this.saleDateTo,
  });

  /// Парсит товар из JSON (контракт §2.2, `Product.fromJson`).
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
      } on Exception catch (_) {}
    }

    var gallery = <String>[];
    final gal = json['gallery'];
    if (gal is List) {
      gallery = List<String>.from(gal.map((g) => g.toString()));
    }

    final price = asDouble(json['price']) ?? 0;
    final salePrice = asDouble(json['sale_price']);
    final cardPrice = asDouble(json['card_price']);
    final priceDisplayJson = json['price_display'];
    final priceDisplay = priceDisplayJson is Map<String, dynamic>
        ? ProductPriceDisplay.fromJson(priceDisplayJson)
        : null;
    final discountPercent = asInt(json['discount_percent']);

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
      priceDisplay: priceDisplay,
      discountPercent: discountPercent,
      stock: asInt(json['stock']) ?? 0,
      mainImage: asString(json['main_image']),
      mainImageCard: asString(json['main_image_card']),
      mainImageDetail: asString(json['main_image_detail']),
      mainImageThumb: asString(json['main_image_thumb']),
      mainImageOriginal: asString(json['main_image_original']),
      isNew: json['is_new'] == true,
      gallery: gallery,
      brand: asString(json['brand']),
      isOriginal: asBool(json['is_original']) ?? false,
      averageRating: asDouble(json['average_rating']) ?? 0,
      reviewCount: asInt(json['review_count']) ?? 0,
      attributes: attributes,
      badge:
          ProductBadge.resolve(json['badges']) ??
          (json['badge'] != null
              ? ProductBadge(text: json['badge'].toString())
              : null),
      videoUrl: videoUrl,
      saleDateFrom: asString(json['sale_date_from']) != null
          ? DateTime.tryParse(asString(json['sale_date_from'])!)
          : null,
      saleDateTo: asString(json['sale_date_to']) != null
          ? DateTime.tryParse(asString(json['sale_date_to'])!)
          : null,
    );
  }

  /// ID товара.
  final int id;

  /// Название.
  final String name;

  /// Slug (URL).
  final String slug;

  /// SKU (артикул).
  final String? sku;

  /// Базовая цена, RUB.
  final double price;

  /// Цена со скидкой, RUB.
  final double? salePrice;

  /// Цена по Б-карте, RUB.
  final double? cardPrice;

  /// Отображение цены с сервера (SSOT, `price_display`).
  final ProductPriceDisplay? priceDisplay;

  /// Процент скидки с сервера (SSOT).
  final int? discountPercent;

  /// Остаток на складе.
  final int stock;

  /// Главное изображение (original).
  final String? mainImage;

  /// Изображение (card, 500×500).
  final String? mainImageCard;

  /// Изображение (detail).
  final String? mainImageDetail;

  /// Изображение (thumb).
  final String? mainImageThumb;

  /// Изображение (original, без сжатия).
  final String? mainImageOriginal;

  /// Новинка (`is_new`).
  final bool isNew;

  /// Галерея (URL).
  final List<String> gallery;

  /// Бренд.
  final String? brand;

  /// Товар «Оригинал» (SSOT сервера: is_original).
  final bool isOriginal;

  /// Средний рейтинг (0–5).
  final double averageRating;

  /// Количество отзывов.
  final int reviewCount;

  /// Атрибуты (JSON).
  final Map<String, dynamic>? attributes;

  /// Бейдж (метка `new`/`sale`/…, цвет, тип) — единый VO.
  final ProductBadge? badge;

  /// URL видео.
  final String? videoUrl;

  /// Дата начала акции.
  final DateTime? saleDateFrom;

  /// Дата окончания акции.
  final DateTime? saleDateTo;

  /// JSON для кэша/передачи.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'sku': sku,
      'price': price,
      'sale_price': salePrice,
      'card_price': cardPrice,
      'price_display': priceDisplay?.toJson(),
      'discount_percent': discountPercent,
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
      'badges': badge?.toJson(),
      'video_url': videoUrl,
      'sale_date_from': saleDateFrom?.toIso8601String(),
      'sale_date_to': saleDateTo?.toIso8601String(),
    };
  }

  /// Есть ли скидка (`salePrice < price`).
  bool get hasSale => salePrice != null && salePrice! > 0 && salePrice! < price;

  /// В наличии ли.
  bool get inStock => stock > 0;

  /// Есть ли видео.
  bool get hasVideo => videoUrl != null && videoUrl!.isNotEmpty;

  // 🔥 Есть ли действующая акция со сроком
  /// Активна ли дата акции.
  bool get hasActiveSaleDate =>
      hasSale && saleDateTo != null && saleDateTo!.isAfter(DateTime.now());

  /// Дата окончания акции.
  DateTime? get saleEndDate => saleDateTo;

  // 🔥 ВИДЕО ДЛЯ ВОСПРОИЗВЕДЕНИЯ — всегда основной домен
  /// URL видео для воспроизведения.
  String? get videoUrlForPlayback {
    if (videoUrl == null) return null;
    return videoUrl!.replaceFirst(ApiConfig.cdnUrl, ApiConfig.baseUrl);
  }

  /// Итоговая цена: SSOT с сервера (`price_display.primaryPrice`),
  /// fallback — локальный расчёт для старых данных без `price_display`.
  double get effectivePrice {
    final fromServer = priceDisplay?.primaryPrice;
    if (fromServer != null) return fromServer;
    if (hasSale) return salePrice!;
    if (cardPrice != null && cardPrice! < price) return cardPrice!;
    return price;
  }

  /// Процент скидки (0–100): SSOT с сервера (discount_percent).
  /// Нет с сервера -> 0 (не показываем скидку, без саморасчёта).
  int get salePercent {
    if (!hasSale) return 0;
    return discountPercent != null && discountPercent! > 0
        ? discountPercent!
        : 0;
  }

  /// Все изображения (главное + галерея).
  List<String> get allImages {
    final images = <String>[];
    if (mainImage != null && mainImage!.isNotEmpty) images.add(mainImage!);
    for (final img in gallery) {
      if (img != mainImage) images.add(img);
    }
    return images;
  }

  // 🔥 Возвращает URL с CDN для быстрой загрузки из любого региона
  /// URL главного изображения.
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
  /// Все изображения через CDN.
  List<String> get allImagesCdn {
    return allImages.map(CdnService.imageUrl).toList();
  }
}
