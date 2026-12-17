// lib/services/filters_service.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// FiltersService — доступные фильтры с СЕРВЕРА (единый источник).
/// Сервер отдаёт цвета по текущим условиям (brand/category/price/stock).
class FiltersService {
  static const _logTag = 'FiltersService';

  /// SSOT: схема фильтров с сервера (id/type/label/options) — для динамического рендера.
  /// GET /api/products?limit=1 → data.filters (или /api/search?q=... → data.filters).
  static Future<List<Map<String, dynamic>>> schema({
    String? q,
    int? categoryId,
    String? brand,
    double? priceFrom,
    double? priceTo,
    String? stock,
  }) async {
    final params = <String, String>{'limit': '1'};
    if (q != null && q.isNotEmpty) params['q'] = q;
    if (categoryId != null && categoryId > 0) {
      params['category'] = categoryId.toString();
    }
    if (brand != null && brand.isNotEmpty) params['brand'] = brand;
    if (priceFrom != null && priceFrom > 0) {
      params['price_from'] = priceFrom.toString();
    }
    if (priceTo != null && priceTo > 0) {
      params['price_to'] = priceTo.toString();
    }
    if (stock != null && stock != 'all') params['stock'] = stock;
    final qs = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    final url = (q != null && q.isNotEmpty)
        ? '/api/search?$qs'
        : '/api/products?$qs';
    final result = await ApiService.get(url);
    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'schema() failed: ${result.errorOrNull?.message}',
      );
      return [];
    }
    final data = result.valueOrNull?['data'];
    final filters = data is Map ? data['filters'] : null;
    if (filters is! List) return [];
    return filters.whereType<Map<String, dynamic>>().toList();
  }

  /// Цвета: [{name, hex}, ...] для текущих фильтров.
  static Future<List<Map<String, dynamic>>> colors({
    String? brand,
    int? categoryId,
    double? priceFrom,
    double? priceTo,
    String? stock,
    String? q,
  }) async {
    final params = <String, String>{};
    if (brand != null && brand.isNotEmpty) params['brand'] = brand;
    if (categoryId != null) params['category'] = categoryId.toString();
    if (priceFrom != null) params['price_from'] = priceFrom.toString();
    if (priceTo != null) params['price_to'] = priceTo.toString();
    // Цена фильтра — в валюте пользователя (сервер конвертирует в RUB).
    if (priceFrom != null || priceTo != null) params['price_in'] = 'user';
    if (stock != null && stock != 'all') params['stock'] = stock;
    if (q != null && q.isNotEmpty) params['q'] = q;

    final qs = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    final url = qs.isEmpty ? '/api/filters/colors' : '/api/filters/colors?$qs';

    final result = await ApiService.get(url);
    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'colors() failed: ${result.errorOrNull?.message}',
      );
      return [];
    }
    final data = result.valueOrNull?['data'];
    if (data is! List) return [];
    return data.whereType<Map<String, dynamic>>().toList();
  }

  /// Бренды: [{name, logo_url, initials}, ...] по текущим фильтрам.
  static Future<List<Map<String, dynamic>>> brands({
    String? brand,
    int? categoryId,
    double? priceFrom,
    double? priceTo,
    String? stock,
    String? q,
  }) async {
    final params = <String, String>{};
    if (brand != null && brand.isNotEmpty) params['brand'] = brand;
    if (categoryId != null) params['category'] = categoryId.toString();
    if (priceFrom != null) params['price_from'] = priceFrom.toString();
    if (priceTo != null) params['price_to'] = priceTo.toString();
    // Цена фильтра — в валюте пользователя (сервер конвертирует в RUB).
    if (priceFrom != null || priceTo != null) params['price_in'] = 'user';
    if (stock != null && stock != 'all') params['stock'] = stock;
    if (q != null && q.isNotEmpty) params['q'] = q;

    final qs = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    final url = qs.isEmpty ? '/api/filters/brands' : '/api/filters/brands?$qs';

    final result = await ApiService.get(url);
    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'brands() failed: ${result.errorOrNull?.message}',
      );
      return [];
    }
    final data = result.valueOrNull?['data'];
    if (data is! List) return [];
    return data.whereType<Map<String, dynamic>>().toList();
  }

  /// Коллекции: [{name}, ...] по текущим фильтрам (как brands/colors).
  static Future<List<Map<String, dynamic>>> collections({
    String? brand,
    int? categoryId,
    double? priceFrom,
    double? priceTo,
    String? stock,
    String? q,
  }) async {
    final params = <String, String>{};
    if (brand != null && brand.isNotEmpty) params['brand'] = brand;
    if (categoryId != null) params['category'] = categoryId.toString();
    if (priceFrom != null) params['price_from'] = priceFrom.toString();
    if (priceTo != null) params['price_to'] = priceTo.toString();
    // Цена фильтра — в валюте пользователя (сервер конвертирует в RUB).
    if (priceFrom != null || priceTo != null) params['price_in'] = 'user';
    if (stock != null && stock != 'all') params['stock'] = stock;
    if (q != null && q.isNotEmpty) params['q'] = q;

    final qs = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    final url = qs.isEmpty
        ? '/api/filters/collections'
        : '/api/filters/collections?$qs';

    final result = await ApiService.get(url);
    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'collections() failed: ${result.errorOrNull?.message}',
      );
      return [];
    }
    final data = result.valueOrNull?['data'];
    if (data is! List) return [];
    return data.whereType<Map<String, dynamic>>().toList();
  }
}
