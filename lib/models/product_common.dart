// lib/models/product_common.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/product_price_display.dart';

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
