// lib/models/product_detail.dart
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/services/cdn_service.dart';

class ProductDetail {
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
    this.crossSells = const [],
    this.upsells = const [],
    this.variantGroup,
    this.variants = const [],
    this.reviews = const [],
    this.reviewPhotos = const [],
    this.questionCount = 0,
    this.delivery,
    this.badge,
    this.badgeColor,
    this.purchased = false,
    this.alreadyRated = false,
    this.purchaseItem,
    this.videoUrl,
    this.saleDateFrom,
    this.saleDateTo,
  });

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
      } catch (_) {}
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
      } catch (_) {}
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

    String? badge;
    String? badgeColor;
    final badges = json['badges'];
    if (badges is Map && badges.containsKey(product['id']?.toString())) {
      final b = badges[product['id'].toString()];
      if (b is Map) {
        badge = (b['text'] ?? b['title'] ?? '').toString();
        badgeColor = b['color']?.toString();
      }
    }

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
      crossSells: crossSells,
      upsells: upsells,
      variantGroup: variantGroup,
      variants: variants,
      reviews: reviews,
      reviewPhotos: reviewPhotos,
      questionCount: asInt(json['question_count']) ?? 0,
      delivery: delivery,
      badge: badge,
      badgeColor: badgeColor,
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

  final int id;
  final String name;
  final String slug;
  final String? sku;
  final String? article;
  final double price;
  final double? salePrice;
  final double? cardPrice;
  final int stock;
  final String? mainImage;
  final String? mainImageCard;
  final String? mainImageDetail;
  final String? mainImageThumb;
  final String? mainImageOriginal;
  final List<String> gallery;
  final String? brand;
  final String? brandSlug;
  final String? description;
  final double averageRating;
  final int reviewCount;
  final Map<String, dynamic>? attributes;
  final List<ProductCrossSell> crossSells;
  final List<ProductCrossSell> upsells;
  final String? variantGroup;
  final List<VariantItem> variants;
  final List<ProductReview> reviews;
  final List<String> reviewPhotos;
  final int questionCount;
  final DeliveryEstimate? delivery;
  final String? badge;
  final String? badgeColor;
  final bool purchased;
  final bool alreadyRated;
  final Map<String, dynamic>? purchaseItem;
  final String? videoUrl;
  final DateTime? saleDateFrom;
  final DateTime? saleDateTo;

  bool get hasSale => salePrice != null && salePrice! > 0 && salePrice! < price;
  bool get inStock => stock > 0;
  bool get hasVideo => videoUrl != null && videoUrl!.isNotEmpty;

  // 🔥 Есть ли действующая акция со сроком
  bool get hasActiveSaleDate =>
      hasSale && saleDateTo != null && saleDateTo!.isAfter(DateTime.now());
  DateTime? get saleEndDate => saleDateTo;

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
      'brand': brand ?? '',
      'category_id': null,
      'unavailable': false,
    };
  }
}

class VariantItem {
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
  final int id;
  final String label;
  final double price;
  final double? cardPrice;
  final int stock;
  final bool inStock;
  final String slug;
  final String name;
}

class ProductCrossSell {
  ProductCrossSell({
    required this.id,
    required this.name,
    required this.slug,
    required this.price,
    required this.stock,
    this.salePrice,
    this.cardPrice,
    this.mainImage,
    this.mainImageCard,
    this.mainImageDetail,
    this.mainImageThumb,
    this.gallery = const [],
    this.videoUrl,
  });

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
      mainImage: asString(json['main_image']),
      mainImageCard: asString(json['main_image_card']),
      mainImageDetail: asString(json['main_image_detail']),
      mainImageThumb: asString(json['main_image_thumb']),
      gallery: gallery,
      stock: asInt(json['stock']) ?? 0,
      videoUrl: videoUrl,
    );
  }
  final int id;
  final String name;
  final String slug;
  final double price;
  final double? salePrice;
  final double? cardPrice;
  final String? mainImage;
  final String? mainImageCard;
  final String? mainImageDetail;
  final String? mainImageThumb;
  final List<String> gallery;
  final int stock;
  final String? videoUrl;

  bool get hasSale => salePrice != null && salePrice! > 0 && salePrice! < price;
  bool get hasVideo => videoUrl != null && videoUrl!.isNotEmpty;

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

  String get imageUrl {
    if (mainImage != null && mainImage!.isNotEmpty) {
      return CdnService.imageUrl(mainImage);
    }
    return '';
  }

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

class ProductReview {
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
      } catch (_) {}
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
  final int id;
  final int userId;
  final String userName;
  final int rating;
  final String? text;
  final String? pros;
  final String? cons;
  final String? video;
  final String? videoPreview;
  final List<String> photos;
  final bool isPinned;
  final String? pinnedAt;
  final String createdAt;

  String get firstName => userName.split(' ').first;
}

class DeliveryEstimate {
  DeliveryEstimate({
    required this.title,
    required this.subtitle,
    required this.city,
    this.providers = const [],
  });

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
    );
  }
  final String title;
  final String subtitle;
  final String city;
  final List<String> providers;
}
