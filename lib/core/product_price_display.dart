/// Отображение цены товара: скидка / карта / обычная (VO).
/// SSOT — сервер (`ProductPrice::displayFor`), Flutter только отображает.
class ProductPriceDisplay {
  /// Создаёт [ProductPriceDisplay].
  const ProductPriceDisplay({
    required this.primaryPrice,
    required this.strikethroughSecondary,
    required this.isSale,
    required this.showCardIcon,
    this.secondaryPrice,
  });

  /// Парсит `price_display` с сервера (правило 120: сервер считает).
  factory ProductPriceDisplay.fromJson(Map<String, dynamic> json) {
    final kind = json['primary_kind'] as String? ?? 'regular';
    return ProductPriceDisplay(
      primaryPrice: (json['primary'] as num).toDouble(),
      secondaryPrice: json['secondary'] != null
          ? (json['secondary'] as num).toDouble()
          : null,
      strikethroughSecondary: json['secondary_strikethrough'] == true,
      isSale: kind == 'sale',
      showCardIcon: json['show_card_icon'] == true,
    );
  }

  /// Fallback для старых данных без `price_display` (правило 120).
  /// Зеркало серверного `ProductPrice::displayFor`:
  /// sale → card (только при карте) → price.
  /// Гость видит `card_price` как стимул (secondary = price, без зачёркивания).
  factory ProductPriceDisplay.fallback({
    required double price,
    double? salePrice,
    double? cardPrice,
    bool hasCard = false,
  }) {
    final hasSale = salePrice != null && salePrice < price;
    if (hasSale) {
      return ProductPriceDisplay(
        primaryPrice: salePrice,
        secondaryPrice: price,
        strikethroughSecondary: true,
        isSale: true,
        showCardIcon: false,
      );
    }
    if (cardPrice != null && cardPrice < price) {
      if (hasCard) {
        return ProductPriceDisplay(
          primaryPrice: cardPrice,
          secondaryPrice: price,
          strikethroughSecondary: true,
          isSale: false,
          showCardIcon: true,
        );
      }
      // Гость: стимул card_price, price серым без зачёркивания.
      return ProductPriceDisplay(
        primaryPrice: cardPrice,
        secondaryPrice: price,
        strikethroughSecondary: false,
        isSale: false,
        showCardIcon: true,
      );
    }
    return ProductPriceDisplay(
      primaryPrice: price,
      strikethroughSecondary: false,
      isSale: false,
      showCardIcon: false,
    );
  }

  /// Сериализация обратно в `price_display` (для кэша/передачи).
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'primary': primaryPrice,
      'primary_kind': isSale ? 'sale' : 'card',
      'secondary': secondaryPrice,
      'secondary_strikethrough': strikethroughSecondary,
      'show_card_icon': showCardIcon,
    };
  }

  /// Основная цена (крупная).
  final double primaryPrice;

  /// Зачёркнутая цена (если есть).
  final double? secondaryPrice;

  /// Зачёркивать secondary.
  final bool strikethroughSecondary;

  /// Это акционная цена (sale).
  final bool isSale;

  /// Показывать иконку Б-карты.
  final bool showCardIcon;
}
