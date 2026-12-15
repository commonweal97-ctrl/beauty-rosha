// lib/screens/catalog/also_products_pager.dart
//
// Пагинация блока «Показать ещё» (рекомендации/похожие товары) в каталоге.
// Состояние (products/loading/hasMore/page) вынесено из _CatalogScreenState.

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter/foundation.dart';

/// Пагинатор «Показать ещё»: рекомендации/похожие товары.
class AlsoProductsPager extends ChangeNotifier {
  static const _logTag = 'AlsoProductsPager';

  final List<Product> _products = [];
  bool _loading = false;
  bool _hasMore = true;
  int _page = 1;

  /// Загруженные товары блока «Показать ещё».
  List<Product> get products => _products;

  /// Идёт загрузка.
  bool get loading => _loading;

  /// Есть ли ещё страницы.
  bool get hasMore => _hasMore;

  /// Загружает следующую страницу.
  ///
  /// [catalogProducts] — товары основного каталога (исключаются из выдачи).
  /// [loadSimilar] — загрузчик похожих товаров (первая страница).
  Future<void> loadNext({
    required List<Product> catalogProducts,
    required Future<List<Product>> Function(int productId) loadSimilar,
  }) async {
    if (_loading || !_hasMore) return;

    _loading = true;
    notifyListeners();

    try {
      final existingIds = <int>{}
        ..addAll(catalogProducts.map((p) => p.id))
        ..addAll(_products.map((p) => p.id));

      var newProducts = <Product>[];
      var hasMoreFromApi = true;

      if (_page == 1) {
        final firstProductId = catalogProducts.isNotEmpty
            ? catalogProducts.first.id
            : null;

        if (firstProductId != null) {
          final similarProducts = await loadSimilar(firstProductId);

          newProducts = similarProducts
              .where((p) => !existingIds.contains(p.id))
              .toList();
        }

        _page = 2;
        hasMoreFromApi = true;
      } else {
        final apiPage = _page - 1;

        final result = await ApiService.get(
          '/api/recommendations/user',
          queryParams: {'page': apiPage.toString(), 'limit': '24'},
        );

        if (result.isFailure) {
          AppLogger.warning(
            _logTag,
            'loadAlsoProducts(page=$apiPage) failed: '
            '${result.errorOrNull?.message}',
          );
          hasMoreFromApi = false;
        } else {
          final data = result.valueOrNull?['data'];
          final productsJson = _extractProductList(data);
          hasMoreFromApi = asBool(asMap(data)?['has_more']) ?? false;

          final allProducts = productsJson
              .whereType<Map<String, dynamic>>()
              .map(Product.fromJson)
              .toList();
          newProducts = allProducts
              .where((p) => !existingIds.contains(p.id))
              .toList();
        }
      }

      _products.addAll(newProducts);
      _loading = false;

      if (newProducts.isNotEmpty) {
        _page++;
      } else if (_page == 2) {
        _page++;
        _hasMore = true;
      } else {
        _hasMore = hasMoreFromApi;
      }

      notifyListeners();
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'loadAlsoProducts failed', e, st);
      _loading = false;
      _hasMore = false;
      notifyListeners();
    }
  }

  /// Сбрасывает пагинацию (после смены фильтров/сортировки).
  void reset() {
    _products.clear();
    _page = 1;
    _hasMore = true;
    notifyListeners();
  }

  List<dynamic> _extractProductList(dynamic data) {
    if (data is Map) {
      final raw = asMap(data)?['products'];
      if (raw is List) return raw;
      return const [];
    }
    if (data is List) return data;
    return const [];
  }
}
