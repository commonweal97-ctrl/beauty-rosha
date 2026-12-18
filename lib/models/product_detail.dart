// lib/models/product_detail.dart
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/product_price_display.dart';
import 'package:beauty_rosha/models/product_badge.dart';
import 'package:beauty_rosha/services/cdn_service.dart';

/// Детальная карточка товара (§2.2: `data.product`).
/// Поля: цены, галерея, варианты, отзывы, доставка, кросс-сейлы.
/// Общая логика цены/скидок/изображений для ProductDetail и ProductCrossSell (SSOT).
/// Требует поля: price, salePrice, cardPrice, videoUrl, mainImage, gallery.
/// Общая логика цены/скидок/изображений для ProductDetail и ProductCrossSell (SSOT).
mixin ProductCommon {
  /// Базовая цена, RUB.
  double get price;

  /// Цена со скидкой, RUB (если акция).
  double? get salePrice;

  /// Цена по Б-карте, RUB.
  double? get cardPrice;

  /// Отображение цены с сервера (SSOT, `price_display`).
  ProductPriceDisplay? get priceDisplay;

  /// URL видео.
  String? get videoUrl;

  /// Главное изображение (original).
  String? get mainImage;

  /// Галерея (URL).
  List<String> get gallery;

  /// Есть ли скидка (`salePrice < price`).
  bool get hasSale => salePrice != null && salePrice! > 0 && salePrice! < price;

  /// Есть ли видео.
  bool get hasVideo => videoUrl != null && videoUrl!.isNotEmpty;

  /// URL видео для воспроизведения (mp4/HLS).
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

  /// Процент скидки с сервера (если передан).
  int? get serverDiscountPercent => null;

  /// Процент скидки (0–100): SSOT с сервера (discount_percent).
  /// Нет с сервера -> 0 (не показываем скидку, без саморасчёта).
  int get salePercent {
    if (!hasSale) return 0;
    final fromServer = serverDiscountPercent;
    return fromServer != null && fromServer > 0 ? fromServer : 0;
  }

  /// Все изображения (главное + галерея, без дублей).
  List<String> get allImages {
    final images = <String>[];
    if (mainImage != null && mainImage!.isNotEmpty) images.add(mainImage!);
    for (final img in gallery) {
      if (img != mainImage) images.add(img);
    }
    return images;
  }
}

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
  });

  /// Парсит `data.product` (обёртка `data` — контракт §2.2).
  factory ProductDetail.fromJson(Map<String, dynamic> json) {
    final product = asMap(json['product']) ?? json;

    AppLogger.info(_logTag, 'Ключи product: ${product.keys.toList()}');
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

/// Вариант товара (цвет/объём).
class VariantItem {
  /// Создаёт вариант.
  VariantItem({
    required this.id,
    required this.label,
    required this.price,
    required this.stock,
    required this.inStock,
    required this.slug,
    required this.name,
    this.cardPrice,
  });

  /// Парсит вариант из JSON.
  factory VariantItem.fromJson(Map<String, dynamic> json) {
    return VariantItem(
      id: (json['id'] as num).toInt(),
      label: (json['label'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      cardPrice: json['card_price'] != null
          ? (json['card_price'] as num).toDouble()
          : null,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      inStock: json['in_stock'] == true,
      slug: (json['slug'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
    );
  }

  /// ID варианта.
  final int id;

  /// Подпись (например, «Красный»).
  final String label;

  /// Цена, RUB.
  final double price;

  /// Цена по Б-карте, RUB.
  final double? cardPrice;

  /// Остаток.
  final int stock;

  /// В наличии.
  final bool inStock;

  /// Slug варианта.
  final String slug;

  /// Название варианта.
  final String name;
}

/// Кросс-сейл (рекомендация §2.2, P1-9).
class ProductCrossSell with ProductCommon {
  /// Создаёт кросс-сейл.
  ProductCrossSell({
    required this.id,
    required this.name,
    required this.slug,
    required this.price,
    required this.stock,
    this.salePrice,
    this.cardPrice,
    this.priceDisplay,
    this.discountPercent,
    this.mainImage,
    this.mainImageCard,
    this.mainImageDetail,
    this.mainImageThumb,
    this.gallery = const [],
    this.videoUrl,
  });

  /// Парсит кросс-сейл из JSON.
  factory ProductCrossSell.fromJson(Map<String, dynamic> json) {
    var gallery = <String>[];
    final gal = json['gallery'];
    if (gal is List) {
      gallery = List<String>.from(gal.map((g) => g.toString()));
    }

    String? videoUrl;
    if (json['video_url'] != null && json['video_url'].toString().isNotEmpty) {
      final raw = json['video_url'].toString();
      videoUrl = raw.startsWith('http') ? raw : '${ApiConfig.baseUrl}/$raw';
    }

    return ProductCrossSell(
      id: asInt(json['id']) ?? 0,
      name: asString(json['name']) ?? '',
      slug: asString(json['slug']) ?? '',
      price: asDouble(json['price']) ?? 0,
      salePrice: asDouble(json['sale_price']),
      cardPrice: asDouble(json['card_price']),
      priceDisplay: json['price_display'] is Map<String, dynamic>
          ? ProductPriceDisplay.fromJson(
              json['price_display'] as Map<String, dynamic>,
            )
          : null,
      discountPercent: asInt(json['discount_percent']),
      mainImage: asString(json['main_image']),
      mainImageCard: asString(json['main_image_card']),
      mainImageDetail: asString(json['main_image_detail']),
      mainImageThumb: asString(json['main_image_thumb']),
      gallery: gallery,
      stock: asInt(json['stock']) ?? 0,
      videoUrl: videoUrl,
    );
  }

  /// ID товара.
  final int id;

  /// Название.
  final String name;

  /// Slug.
  final String slug;

  /// Цена, RUB.
  @override
  final double price;

  /// Цена со скидкой, RUB.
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

  /// Главное изображение (original).
  @override
  final String? mainImage;

  /// Изображение (card).
  final String? mainImageCard;

  /// Изображение (detail).
  final String? mainImageDetail;

  /// Изображение (thumb).
  final String? mainImageThumb;

  /// Галерея.
  @override
  final List<String> gallery;

  /// Остаток.
  final int stock;

  /// URL видео.
  @override
  final String? videoUrl;

  /// URL главного изображения.
  String get imageUrl {
    if (mainImage != null && mainImage!.isNotEmpty) {
      return CdnService.imageUrl(mainImage);
    }
    return '';
  }

  /// Данные для корзины.
  Map<String, dynamic> toCartItem({int quantity = 1}) {
    return {
      'product_id': id,
      'quantity': quantity,
      'name': name,
      'slug': slug,
      'price': price,
      'sale_price': salePrice,
      'card_price': cardPrice,
      'main_image': mainImage ?? '',
      'stock': stock,
      'brand': '',
      'category_id': null,
      'unavailable': false,
    };
  }
}

/// Отзыв на товар.
class ProductReview {
  /// Создаёт отзыв.
  ProductReview({
    required this.id,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.createdAt,
    this.text,
    this.pros,
    this.cons,
    this.video,
    this.videoPreview,
    this.photos = const [],
    this.isPinned = false,
    this.pinnedAt,
  });

  /// Парсит отзыв из JSON.
  factory ProductReview.fromJson(Map<String, dynamic> json) {
    var photos = <String>[];
    final p = json['photos'] ?? json['images'];
    if (p is List) {
      photos = List<String>.from(p.map((ph) => ph.toString()));
    } else if (p is String && p.isNotEmpty) {
      try {
        final decoded = jsonDecode(p);
        if (decoded is List) {
          photos = List<String>.from(decoded.map((ph) => ph.toString()));
        }
      } on Exception catch (_) {}
    }

    return ProductReview(
      id: asInt(json['id']) ?? 0,
      userId: asInt(json['user_id']) ?? 0,
      userName: asString(json['user_name']) ?? 'Аноним',
      rating: asInt(json['rating']) ?? 0,
      text: asString(json['text']),
      pros: asString(json['pros']),
      cons: asString(json['cons']),
      video: asString(json['video']),
      videoPreview: asString(json['video_preview']),
      photos: photos,
      isPinned: asBool(json['is_pinned']) ?? false,
      pinnedAt: asString(json['pinned_at']),
      createdAt: asString(json['created_at']) ?? '',
    );
  }

  /// ID отзыва.
  final int id;

  /// ID пользователя.
  final int userId;

  /// Имя пользователя.
  final String userName;

  /// Оценка (1–5).
  final int rating;

  /// Текст отзыва.
  final String? text;

  /// Плюсы.
  final String? pros;

  /// Минусы.
  final String? cons;

  /// Видео (URL, .mp4).
  final String? video;

  /// Превью видео.
  final String? videoPreview;

  /// Фото (URL).
  final List<String> photos;

  /// Закреплён ли.
  final bool isPinned;

  /// Когда закреплён.
  final String? pinnedAt;

  /// Дата создания.
  final String createdAt;

  /// Имя (первое слово).
  String get firstName => userName.split(' ').first;
}

/// Оценка доставки (город, сроки, провайдеры).
class DeliveryEstimate {
  /// Создаёт оценку.
  DeliveryEstimate({
    required this.title,
    required this.subtitle,
    required this.city,
    this.providers = const [],
    this.methods = const [],
    this.progress,
  });

  /// Парсит из JSON.
  factory DeliveryEstimate.fromJson(Map<String, dynamic> json) {
    return DeliveryEstimate(
      title: asString(json['title']) ?? '',
      subtitle: asString(json['subtitle']) ?? '',
      city: asString(json['city']) ?? '',
      providers:
          (json['providers'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      methods:
          (json['delivery_methods'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      progress: json['delivery_progress'] is Map<String, dynamic>
          ? DeliveryProgress.fromJson(
              json['delivery_progress'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  /// Заголовок («Доставка»).
  final String title;

  /// Подзаголовок (срок).
  final String subtitle;

  /// Город.
  final String city;

  /// Провайдеры (FivePost, СДЭК, …).
  final List<String> providers;

  /// Доступные способы доставки (SSOT с сервера):
  /// `pickup-store` / `pickup-point` / `courier`.
  /// Пусто — старый сервер, клиент использует fallback.
  final List<String> methods;

  /// Прогресс до бесплатной доставки (SSOT с сервера).
  /// null — старый сервер, клиент использует fallback.
  final DeliveryProgress? progress;
}

/// Прогресс до бесплатной доставки — считает сервер
/// (`estimate.delivery_progress`), Flutter только рисует
/// (правило 127: без разброса логики).
class DeliveryProgress {
  /// Создаёт прогресс.
  const DeliveryProgress({
    required this.stage,
    required this.provider,
    required this.providerLabel,
    required this.threshold,
    required this.remaining,
    required this.progress,
    required this.isFree,
  });

  /// Парсит из JSON.
  factory DeliveryProgress.fromJson(Map<String, dynamic> json) {
    return DeliveryProgress(
      stage: asString(json['stage']) ?? '',
      provider: asString(json['provider']) ?? '',
      providerLabel: asString(json['provider_label']) ?? '',
      threshold: (json['threshold'] as num?)?.toDouble() ?? 0,
      remaining: (json['remaining'] as num?)?.toDouble() ?? 0,
      progress: (json['progress'] as num?)?.toDouble() ?? 0,
      isFree: json['is_free'] == true,
    );
  }

  /// Стадия: `ozon` / `other` / `all_open`.
  final String stage;

  /// Код провайдера (`ozon` / `other` / '').
  final String provider;

  /// Лейбл провайдера («Ozon», «СДЭК, Яндекс, Почты»).
  final String providerLabel;

  /// Порог бесплатной доставки (RUB).
  final double threshold;

  /// Осталось до порога (RUB).
  final double remaining;

  /// Прогресс 0..1.
  final double progress;

  /// Всё бесплатно.
  final bool isFree;
}
