// lib/models/filter_result.dart
//
// FilterResult — VO (value object) для результата выбора фильтров в FilterScreen.
//
// Ozon-уровень: FilterScreen НЕ трогает CatalogProvider (никаких setBrand/setColor).
// Хранит локальное состояние, при «Применить» → Navigator.pop(FilterResult).
// CatalogScreen применяет результат к СВОЕМУ (shell) catalog → loadProducts.
//
// Поля соответствуют фильтрам API /api/products:
//   category_id, brand, color, stock, price_from, price_to.

class FilterResult {
  final int? categoryId;
  final String? brand;
  final String? color;
  final String? stock; // 'all' | 'in_stock' | 'out_of_stock'
  final double? priceFrom;
  final double? priceTo;

  const FilterResult({
    this.categoryId,
    this.brand,
    this.color,
    this.stock,
    this.priceFrom,
    this.priceTo,
  });

  /// Пустой результат (все фильтры сброшены).
  const FilterResult.empty()
      : categoryId = null,
        brand = null,
        color = null,
        stock = null,
        priceFrom = null,
        priceTo = null;

  /// Есть ли активные фильтры (для UI: счётчик / подсветка кнопки).
  bool get hasAny =>
      (brand != null && brand!.isNotEmpty) ||
      (color != null && color!.isNotEmpty) ||
      (stock != null && stock != 'all') ||
      (priceFrom != null && priceFrom! > 0) ||
      (priceTo != null && priceTo! > 0);

  /// Копирование с изменением (immutable).
  FilterResult copyWith({
    int? categoryId,
    String? brand,
    String? color,
    String? stock,
    double? priceFrom,
    double? priceTo,
    bool clearBrand = false,
    bool clearColor = false,
    bool clearStock = false,
    bool clearPrice = false,
  }) {
    return FilterResult(
      categoryId: categoryId ?? this.categoryId,
      brand: clearBrand ? null : (brand ?? this.brand),
      color: clearColor ? null : (color ?? this.color),
      stock: clearStock ? null : (stock ?? this.stock),
      priceFrom: clearPrice ? null : (priceFrom ?? this.priceFrom),
      priceTo: clearPrice ? null : (priceTo ?? this.priceTo),
    );
  }

  /// Для отладки.
  @override
  String toString() =>
      'FilterResult(categoryId=$categoryId, brand=$brand, color=$color, '
      'stock=$stock, priceFrom=$priceFrom, priceTo=$priceTo)';
}
