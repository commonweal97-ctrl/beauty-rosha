// lib/models/product_variant.dart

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
