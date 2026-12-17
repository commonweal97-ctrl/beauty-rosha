// lib/services/catalog_service.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/brand.dart';
import 'package:beauty_rosha/models/category.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Результат каталога (`products`, `total`, `min/maxPrice`, `page(s)`, `badges`).
class CatalogResult {
  /// Создаёт результат.
  CatalogResult({
    required this.products,
    required this.total,
    required this.page,
    required this.pages,
    this.minPrice = 0,
    this.maxPrice = 0,
    this.badges = const [],
  });

  /// Товары.
  final List<Product> products;

  /// Всего.
  final int total;

  /// Мин. цена.
  final double minPrice;

  /// Макс. цена.
  final double maxPrice;

  /// Текущая страница.
  final int page;

  /// Всего страниц.
  final int pages;

  /// Бейджи (метки `new`/`sale`/…).
  final List<Map<String, dynamic>> badges;
}

/// Сервис каталога (`GET /api/products`, `/brands`, `/categories`).
class CatalogService {
  static const _logTag = 'CatalogService';

  /// Товары с фильтрами и пагинацией.
  static Future<CatalogResult> getProducts({
    int page = 1,
    int limit = 24,
    int? categoryId,
    String? brand,
    String sort = 'popular',
    double? priceFrom,
    double? priceTo,
    String stock = 'all',
    String? color,
    String? collection,
  }) async {
    final params = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };

    if (categoryId != null) params['category_id'] = categoryId.toString();
    if (sort != 'popular') params['sort'] = sort;
    if (priceFrom != null) params['price_from'] = priceFrom.toString();
    if (priceTo != null) params['price_to'] = priceTo.toString();
    // Цена фильтра — в валюте пользователя (сервер конвертирует в RUB,
    // единый механизм CurrencyHelper::convertToRub).
    if (priceFrom != null || priceTo != null) params['price_in'] = 'user';
    if (brand != null && brand.isNotEmpty) params['brand'] = brand;
    if (stock != 'all') params['stock'] = stock;
    if (color != null && color.isNotEmpty) params['color'] = color;
    if (collection != null && collection.isNotEmpty) {
      params['collection'] = collection;
    }

    final queryString = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    final url = '/api/products?$queryString';

    AppLogger.info(_logTag, 'GET $url');

    final result = await ApiService.get(url);

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'getProducts failed: ${result.errorOrNull?.message}',
      );
      return CatalogResult(products: [], total: 0, page: 1, pages: 1);
    }

    final response = result.valueOrNull;
    final data = response?['data'];

    if (data is! Map) {
      AppLogger.warning(_logTag, 'getProducts: no data');
      return CatalogResult(products: [], total: 0, page: 1, pages: 1);
    }

    final productsJson = (data['products'] as List?) ?? const [];
    final products = productsJson
        .map((p) => Product.fromJson(p as Map<String, dynamic>))
        .toList();

    AppLogger.info(
      _logTag,
      'getProducts: total=${data['total']}, '
      'loaded=${products.length}',
    );

    // Разбор badges
    final badges = <Map<String, dynamic>>[];
    final rawBadges = data['badges'];

    if (rawBadges is Map) {
      rawBadges.forEach((key, value) {
        if (value is Map) {
          badges.add({
            'product_id': int.tryParse(key.toString()),
            'text': value['text'],
            ...Map<String, dynamic>.from(value),
          });
        }
      });
    } else if (rawBadges is List) {
      for (final b in rawBadges) {
        if (b is Map) {
          badges.add(Map<String, dynamic>.from(b));
        }
      }
    }

    return CatalogResult(
      products: products,
      total: asInt(data['total']) ?? 0,
      minPrice: asDouble(asMap(data['meta'])?['min_price']) ?? 0,
      maxPrice: asDouble(asMap(data['meta'])?['max_price']) ?? 0,
      page: asInt(data['page']) ?? 1,
      pages: asInt(data['pages']) ?? 1,
      badges: badges,
    );
  }

  /// Бренды (строки slug).
  static Future<List<String>> getBrands({int? categoryId}) async {
    final params = categoryId != null ? '?category_id=$categoryId' : '';
    final result = await ApiService.get('/api/brands$params');

    if (result.isFailure) return [];

    final data = result.valueOrNull?['data'];
    if (data is! List) return [];

    return data
        .map(
          (b) =>
              b is String ? b : (asMap(b)?['name'] ?? asMap(b)?['brand'] ?? ''),
        )
        .cast<String>()
        .toList();
  }

  /// Бренды (модели [Brand]).
  static Future<List<Brand>> getBrandsList({int? categoryId}) async {
    final params = categoryId != null ? '?category_id=$categoryId' : '';
    final result = await ApiService.get('/api/brands$params');

    if (result.isFailure) return [];

    final data = result.valueOrNull?['data'];
    if (data is! List) return [];

    return data.whereType<Map<String, dynamic>>().map(Brand.fromJson).toList();
  }

  /// Категории (по бренду/всем).
  static Future<List<Category>> getCategories({String? brand}) async {
    final params = (brand != null && brand.isNotEmpty)
        ? '?brand=${Uri.encodeComponent(brand)}'
        : '';
    final result = await ApiService.get('/api/categories$params');

    if (result.isFailure) return [];

    final data = result.valueOrNull?['data'];
    if (data is! List) return [];

    return data
        .whereType<Map<String, dynamic>>()
        .map(Category.fromJson)
        .toList();
  }

  /// Подкатегории (по parentId).
  static Future<List<Category>> getSubcategories(int parentId) async {
    final result = await ApiService.get(
      '/api/mobile-menu/subcategories?parent_id=$parentId',
    );

    if (result.isFailure) return [];

    final data = result.valueOrNull?['data'];
    if (data is! Map) return [];

    final subJson = (data['subcategories'] as List?) ?? const [];

    return subJson
        .whereType<Map<String, dynamic>>()
        .map(Category.fromJson)
        .toList();
  }
}
