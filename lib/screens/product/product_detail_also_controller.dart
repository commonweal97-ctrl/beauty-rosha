// lib/screens/product/product_detail_also_controller.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/services/recommendation_service.dart';
import 'package:material_ui/material_ui.dart';

/// Пагинация блока «Смотрите также» на экране товара.
class ProductAlsoController extends ChangeNotifier {
  static const _logTag = 'ProductDetailScreen';

  /// Загруженные рекомендации.
  final List<Product> products = [];

  /// Идёт ли загрузка.
  bool loading = false;

  /// Есть ли ещё страницы.
  bool hasMore = true;

  int _page = 1;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Сбрасывает пагинацию при переходе на другой товар.
  ///
  /// Уведомление не отправляет — вызывается внутри `setState` экрана.
  void reset() {
    products.clear();
    _page = 1;
    hasMore = true;
  }

  /// Догружает следующую порцию рекомендаций.
  Future<void> load(
    ProductDetail? product, {
    required WishlistProvider wishlist,
  }) async {
    if (product == null || loading || !hasMore) return;

    loading = true;
    _notify();

    final existingIds = <int>{product.id, ...products.map((p) => p.id)};

    var newProducts = <Product>[];
    var hasMoreFromApi = true;

    if (_page == 1) {
      final result = await RecommendationService.getProductRecommendations(
        product.id,
        limit: 24,
      );

      if (_disposed) return;

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'loadAlsoProducts(product) failed: '
          '${result.errorOrNull?.message}',
        );
        hasMoreFromApi = false;
      } else {
        final data = result.valueOrNull?['data'];
        final productsJson = _extractProductList(data);
        final allProducts = productsJson
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList();
        newProducts = allProducts
            .where((p) => !existingIds.contains(p.id))
            .toList();
        _page = 2;
      }
    } else {
      final apiPage = _page - 1;

      final result = await RecommendationService.getUserRecommendations(
        page: apiPage,
      );

      if (_disposed) return;

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'loadAlsoProducts(user, page=$apiPage) failed: '
          '${result.errorOrNull?.message}',
        );
        hasMoreFromApi = false;
      } else {
        final data = result.valueOrNull?['data'];
        final productsJson = _extractProductList(data);
        hasMoreFromApi = data is Map && data['has_more'] == true;

        final allProducts = productsJson
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList();
        newProducts = allProducts
            .where((p) => !existingIds.contains(p.id))
            .toList();
      }
    }

    if (_disposed) return;

    products.addAll(newProducts);
    loading = false;

    if (newProducts.isNotEmpty) {
      _page++;
    } else if (_page == 2) {
      _page++;
    }

    hasMore = hasMoreFromApi;
    _notify();

    if (newProducts.isNotEmpty) {
      unawaited(wishlist.checkBatch(newProducts.map((p) => p.id).toList()));
    }
  }

  List<dynamic> _extractProductList(dynamic data) {
    if (data is Map) {
      final raw = data['products'];
      if (raw is List) return raw;
      return const [];
    }
    if (data is List) return data;
    return const [];
  }
}
