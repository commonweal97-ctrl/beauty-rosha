// lib/models/product_cross_sell.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/product_price_display.dart';
import 'package:beauty_rosha/models/product_common.dart';
import 'package:beauty_rosha/services/cdn_service.dart';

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
