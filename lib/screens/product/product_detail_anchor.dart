// lib/screens/product/product_detail_anchor.dart
import 'package:beauty_rosha/models/product_detail.dart';

/// Якорь кросс-селлов на экране товара.
///
/// Фиксирует группу кросс-селлов при первой загрузке/переходе на товар вне
/// текущей группы, чтобы блок внизу не «прыгал» при навигации внутри группы.
class ProductDetailAnchor {
  ProductDetail? _anchorProduct;

  /// Зафиксированные кросс-селлы.
  List<ProductCrossSell> crossSells = const [];

  /// Текущий якорный товар.
  ProductDetail? get anchorProduct => _anchorProduct;

  /// Есть ли зафиксированные кросс-селлы.
  bool get hasCrossSells => crossSells.isNotEmpty;

  /// Обновляет фиксацию по загруженному товару и текущему slug.
  void update(ProductDetail product, String currentSlug) {
    final anchor = _anchorProduct;
    if (anchor == null) {
      _anchorProduct = product;
      crossSells = product.crossSells;
      return;
    }

    final inAnchor =
        crossSells.any((cs) => cs.slug == currentSlug) ||
        anchor.slug == currentSlug;
    if (!inAnchor) {
      _anchorProduct = product;
      crossSells = product.crossSells;
    }
  }

  /// Список для блока кросс-селлов: якорный товар первым.
  List<ProductCrossSell> get displayCrossSells {
    final anchor = _anchorProduct;
    if (anchor == null) return crossSells;

    final items = <ProductCrossSell>[
      ProductCrossSell(
        id: anchor.id,
        name: anchor.name,
        slug: anchor.slug,
        price: anchor.price,
        salePrice: anchor.salePrice,
        cardPrice: anchor.cardPrice,
        mainImage: anchor.mainImage,
        gallery: anchor.gallery,
        stock: anchor.stock,
      ),
    ];
    for (final cs in crossSells) {
      if (cs.id != anchor.id) items.add(cs);
    }
    return items;
  }
}
