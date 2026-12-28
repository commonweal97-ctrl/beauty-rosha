// lib/models/product_detail.dart
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/product_price_display.dart';
import 'package:beauty_rosha/models/delivery_estimate.dart';
import 'package:beauty_rosha/models/info_notes.dart';
import 'package:beauty_rosha/models/product_badge.dart';
import 'package:beauty_rosha/models/product_common.dart';
import 'package:beauty_rosha/models/product_cross_sell.dart';
import 'package:beauty_rosha/models/product_feature.dart';
import 'package:beauty_rosha/models/product_review.dart';
import 'package:beauty_rosha/models/product_variant.dart';
import 'package:beauty_rosha/services/cdn_service.dart';

export 'package:beauty_rosha/models/delivery_estimate.dart';
export 'package:beauty_rosha/models/product_common.dart';
export 'package:beauty_rosha/models/product_cross_sell.dart';
export 'package:beauty_rosha/models/product_review.dart';
export 'package:beauty_rosha/models/product_variant.dart';

/// Карточка товара (полное описание + цены + галерея).
class ProductDetail with ProductCommon {
  /// Создаёт карточку товара.
  ProductDetail({
    required this.id,
    required this.name,
    required this.slug,
    required this.price,
    required this.stock,
    this.sku,
    this.article,
    this.salePrice,
    this.cardPrice,
    this.priceDisplay,
    this.discountPercent,
    this.mainImage,
    this.mainImageCard,
    this.mainImageDetail,
    this.mainImageThumb,
    this.mainImageOriginal,
    this.gallery = const [],
    this.brand,
    this.brandSlug,
    this.description,
    this.averageRating = 0,
    this.reviewCount = 0,
    this.attributes,
    this.podeli,
    this.crossSells = const [],
    this.upsells = const [],
    this.variantGroup,
    this.variants = const [],
    this.reviews = const [],
    this.reviewPhotos = const [],
    this.questionCount = 0,
    this.delivery,
    this.badge,
    this.purchased = false,
    this.alreadyRated = false,
    this.purchaseItem,
    this.videoUrl,
    this.saleDateFrom,
    this.saleDateTo,
    this.isOriginal = false,
    this.features = const [],
    this.infoNotes,
  });

  /// Парсит `data.product` (обёртка `data` — контракт §2.2).
  factory ProductDetail.fromJson(Map<String, dynamic> json) {
    final product = asMap(json['product']) ?? json;

    AppLogger.info(_logTag, 'Ключи product: ${product.keys.toList()}');
    final featuresCount = json['features'] is List
        ? (json['features'] as List).length
        : 'no';
    final dataKeysLog =
        'DATA keys: ${json.keys.toList()} | '
        'is_original=${json['is_original']} '
        'features=$featuresCount '
        'info_notes=${json['info_notes'] != null}';
    AppLogger.info(_logTag, dataKeysLog);
    AppLogger.info(_logTag, 'sale_date_from: ${product['sale_date_from']}');
    AppLogger.info(_logTag, 'sale_date_to: ${product['sale_date_to']}');

    var gallery = <String>[];
    final gal = product['gallery'];
    if (gal is List) {
      gallery = List<String>.from(gal.map((g) => g.toString()));
    } else if (gal is String && gal.isNotEmpty) {
      try {
        final decoded = jsonDecode(gal);
        if (decoded is List) {
          gallery = List<String>.from(decoded.map((g) => g.toString()));
        }
      } on Exception catch (_) {}
    }

    Map<String, dynamic>? attributes;
    final attr = product['attributes'];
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

    var crossSells = <ProductCrossSell>[];
    if (json['cross_sells'] is List) {
      crossSells = (asList<Map<String, dynamic>>(json['cross_sells']) ?? [])
          .map(ProductCrossSell.fromJson)
          .toList();
    }

    var upsells = <ProductCrossSell>[];
    if (json['upsells'] != null && json['upsells'] is List) {
      upsells = (asList<Map<String, dynamic>>(json['upsells']) ?? [])
          .map(ProductCrossSell.fromJson)
          .toList();
    }

    String? variantGroup;
    var variants = <VariantItem>[];
    if (product['variant_group'] != null &&
        product['variant_group'].toString().isNotEmpty) {
      variantGroup = product['variant_group'].toString();
    }
    if (product['variants'] is List) {
      variants = (product['variants'] as List)
          .map((v) => VariantItem.fromJson(Map<String, dynamic>.from(v as Map)))
          .toList();
    }

    var reviews = <ProductReview>[];
    if (json['reviews'] is List) {
      reviews = (asList<Map<String, dynamic>>(json['reviews']) ?? [])
          .map(ProductReview.fromJson)
          .toList();
    }

    var reviewPhotos = <String>[];
    if (json['review_photos'] is List) {
      reviewPhotos = (asList<dynamic>(json['review_photos']) ?? const [])
          .map((p) => p.toString())
          .toList();
    }

    DeliveryEstimate? delivery;
    if (json['delivery'] != null && json['delivery'] is Map) {
      delivery = DeliveryEstimate.fromJson(asMap(json['delivery'])!);
    }

    final badge = ProductBadge.resolve(
      json['badges'],
      productId: asInt(product['id']),
    );

    final purchased = asBool(json['purchased']) ?? false;
    final alreadyRated = asBool(json['already_rated']) ?? false;
    Map<String, dynamic>? purchaseItem;
    if (json['purchase_item'] is Map) {
      purchaseItem = asMap(json['purchase_item']);
    }

    String? videoUrl;
    if (product['video_url'] != null &&
        product['video_url'].toString().isNotEmpty) {
      final raw = product['video_url'].toString();
      videoUrl = raw.startsWith('http') ? raw : '${ApiConfig.baseUrl}/$raw';
    }

    var features = <ProductFeature>[];
    if (json['features'] is List) {
      features = (asList<Map<String, dynamic>>(json['features']) ?? [])
          .map(ProductFeature.fromJson)
          .toList();
    }
    InfoNotes? infoNotes;
    if (json['info_notes'] is Map) {
      infoNotes = InfoNotes.fromJson(asMap(json['info_notes'])!);
    }
    final isOriginal =
        (asBool(product['is_original']) ?? asBool(json['is_original'])) ??
        false;

    return ProductDetail(
      id: asInt(product['id']) ?? 0,
      name: asString(product['name']) ?? '',
      slug: asString(product['slug']) ?? '',
      sku: asString(product['sku']),
      article: asString(product['article']),
      price: asDouble(product['price']) ?? 0,
      salePrice: asDouble(product['sale_price']),
      cardPrice: asDouble(product['card_price']),
      priceDisplay: product['price_display'] is Map<String, dynamic>
          ? ProductPriceDisplay.fromJson(
              product['price_display'] as Map<String, dynamic>,
            )
          : null,
      discountPercent: asInt(product['discount_percent']),
      stock: asInt(product['stock']) ?? 0,
      mainImage: asString(product['main_image']),
      mainImageCard: asString(product['main_image_card']),
      mainImageDetail: asString(product['main_image_detail']),
      mainImageThumb: asString(product['main_image_thumb']),
      mainImageOriginal: asString(product['main_image_original']),
      gallery: gallery,
      brand: asString(product['brand']),
      brandSlug: asString(product['brand_slug']),
      description: asString(product['description']),
      averageRating: asDouble(product['average_rating']) ?? 0,
      reviewCount: asInt(product['review_count']) ?? 0,
      attributes: attributes,
      podeli: json['podeli'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['podeli'] as Map)
          : null,
      crossSells: crossSells,
      upsells: upsells,
      variantGroup: variantGroup,
      variants: variants,
      reviews: reviews,
      reviewPhotos: reviewPhotos,
      questionCount: asInt(json['question_count']) ?? 0,
      delivery: delivery,
      badge: badge,
      purchased: purchased,
      alreadyRated: alreadyRated,
      purchaseItem: purchaseItem,
      videoUrl: videoUrl,
      saleDateFrom: asString(product['sale_date_from']) != null
          ? DateTime.tryParse(asString(product['sale_date_from'])!)
          : null,
      saleDateTo: product['sale_date_to'] != null
          ? DateTime.tryParse(product['sale_date_to'].toString())
          : null,
      isOriginal: isOriginal,
      features: features,
      infoNotes: infoNotes,
    );
  }
  static const _logTag = 'ProductDetail';

  /// ID товара.
  final int id;

  /// Название.
  final String name;

  /// Slug (URL).
  final String slug;

  /// SKU (артикул).
  final String? sku;

  /// Артикул производителя.
  final String? article;

  /// Базовая цена, RUB.
  @override
  final double price;

  /// Цена со скидкой, RUB (если акция).
  @override
  final double? salePrice;

  /// Цена по Б-карте, RUB.
  @override
  final double? cardPrice;

  /// Отображение цены с сервера (SSOT).
  @override
  final ProductPriceDisplay? priceDisplay;

  /// Процент скидки с сервера.
  final int? discountPercent;

  @override
  int? get serverDiscountPercent => discountPercent;

  /// Остаток на складе.
  final int stock;

  /// Главное изображение (original).
  @override
  final String? mainImage;

  /// Главное изображение (card, 500×500).
  final String? mainImageCard;

  /// Главное изображение (detail).
  final String? mainImageDetail;

  /// Главное изображение (thumb).
  final String? mainImageThumb;

  /// Главное изображение (original, без сжатия).
  final String? mainImageOriginal;

  /// Галерея (URL).
  @override
  final List<String> gallery;

  /// Бренд.
  final String? brand;

  /// Slug бренда.
  final String? brandSlug;

  /// Описание (HTML).
  final String? description;

  /// Средний рейтинг (0–5).
  final double averageRating;

  /// Количество отзывов.
  final int reviewCount;

  /// Атрибуты (характеристики, JSON).
  final Map<String, dynamic>? attributes;

  /// SSOT: график Подели/Сплит с сервера (installments) + лимит.
  final Map<String, dynamic>? podeli;

  /// Кросс-сейлы (P1-9: deprecated до 27.05.2027, §2.2).
  final List<ProductCrossSell> crossSells;

  /// Апсейлы (рекомендации).
  final List<ProductCrossSell> upsells;

  /// Группа вариантов (цвет/объём).
  final String? variantGroup;

  /// Варианты товара.
  final List<VariantItem> variants;

  /// Отзывы (первые N).
  final List<ProductReview> reviews;

  /// Фото из отзывов.
  final List<String> reviewPhotos;

  /// Количество вопросов.
  final int questionCount;

  /// Оценка доставки.
  final DeliveryEstimate? delivery;

  /// Бейдж (метка, цвет, тип) — единый VO.
  final ProductBadge? badge;

  /// Куплен ли пользователем.
  final bool purchased;

  /// Уже оценён ли.
  final bool alreadyRated;

  /// Данные покупки (для оценки).
  final Map<String, dynamic>? purchaseItem;

  /// URL видео.
  @override
  final String? videoUrl;

  /// Дата начала акции.
  final DateTime? saleDateFrom;

  /// Дата окончания акции.
  final DateTime? saleDateTo;

  /// Товар «Оригинал» (по бренду, SSOT сервера).
  final bool isOriginal;

  /// AI-фичи товара (1 + описание).
  final List<ProductFeature> features;

  /// SSOT текстов/картинок info-попапов.
  final InfoNotes? infoNotes;

  /// В наличии ли.
  bool get inStock => stock > 0;

  // 🔥 Есть ли действующая акция со сроком
  /// Активна ли дата акции (сейчас в диапазоне).
  bool get hasActiveSaleDate =>
      hasSale && saleDateTo != null && saleDateTo!.isAfter(DateTime.now());

  /// Дата окончания акции.
  DateTime? get saleEndDate => saleDateTo;

  /// URL галереи с правильными размерами:
  ///   - main → detail (28 KB)
  ///   - gallery → обычный CDN
  List<String> get allImagesDetail {
    final images = <String>[];
    final mainUrl = imageUrlDetail;
    if (mainUrl.isNotEmpty) {
      images.add(mainUrl);
    }
    for (final img in gallery) {
      if (img != mainImage && img.isNotEmpty) {
        final cdnUrl = CdnService.imageUrl(img);
        if (cdnUrl.isNotEmpty) images.add(cdnUrl);
      }
    }
    return images;
  }

  /// URL главного изображения.
  String get imageUrl {
    if (mainImage != null && mainImage!.isNotEmpty) {
      return CdnService.imageUrl(mainImage);
    }
    return '';
  }

  /// URL картинки для карточки каталога (~11 KB вместо 72 KB).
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

  /// Данные для корзины (`cart_items`: id, qty).
  Map<String, dynamic> toCartItem({int quantity = 1}) {
    return {
      'product_id': id,
      'quantity': quantity,
      'name': name,
      'slug': slug,
      'price': price,
      'sale_price': salePrice,
      'card_price': cardPrice,
      'price_display': priceDisplay?.toJson(),
      'discount_percent': discountPercent,
      'main_image': mainImage ?? '',
      'stock': stock,
      'brand': brand ?? '',
      'category_id': null,
      'unavailable': false,
    };
  }
}
