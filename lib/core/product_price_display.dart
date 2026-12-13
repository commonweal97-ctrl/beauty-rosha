class ProductPriceDisplay {
  const ProductPriceDisplay({
    required this.primaryPrice,
    required this.strikethroughSecondary,
    required this.isSale,
    required this.showCardIcon,
    this.secondaryPrice,
    this.discountAmount,
  });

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

    final resolvedCardPrice = (cardPrice != null && cardPrice > 0)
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
  final double primaryPrice;
  final double? secondaryPrice;
  final bool strikethroughSecondary;
  final bool isSale;
  final bool showCardIcon;
  final double? discountAmount;
}
