/// Отображение цены товара: скидка / карта / обычная (VO).
class ProductPriceDisplay {
  /// Создаёт [ProductPriceDisplay].
  const ProductPriceDisplay({
    required this.primaryPrice,
    required this.strikethroughSecondary,
    required this.isSale,
    required this.showCardIcon,
    this.secondaryPrice,
    this.discountAmount,
  });

  /// Резолвит отображение из цен: sale > card > regular (Ozon-way).
  factory ProductPriceDisplay.resolve({
    required double regularPrice,
    required bool hasActiveCard,
    double? cardPrice,
    double? salePrice,
  }) {
    final hasValidSale =
        salePrice != null && salePrice > 0 && salePrice < regularPrice;
    if (hasValidSale) {
      return ProductPriceDisplay(
        primaryPrice: salePrice,
        secondaryPrice: regularPrice,
        strikethroughSecondary: true,
        isSale: true,
        showCardIcon: false,
        discountAmount: regularPrice - salePrice,
      );
    }

    // SSOT (сервер ProductPrice::effective): card_price применяется ТОЛЬКО
    // при наличии Б-карты (hasActiveCard). Иначе — regularPrice.
    final resolvedCardPrice =
        (hasActiveCard && cardPrice != null && cardPrice > 0)
        ? cardPrice
        : regularPrice;
    final hasDistinctCardPrice = resolvedCardPrice < regularPrice;

    return ProductPriceDisplay(
      primaryPrice: resolvedCardPrice,
      secondaryPrice: hasDistinctCardPrice ? regularPrice : null,
      strikethroughSecondary: hasDistinctCardPrice && hasActiveCard,
      isSale: false,
      showCardIcon: hasDistinctCardPrice,
      discountAmount: hasDistinctCardPrice && hasActiveCard
          ? regularPrice - resolvedCardPrice
          : null,
    );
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

  /// Сумма скидки (если есть).
  final double? discountAmount;
}
