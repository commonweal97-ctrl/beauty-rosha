// lib/services/search_service.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Поиск: результаты и подсказки.
class SearchService {
  static const _logTag = 'SearchService';

  /// Поиск товаров (`/api/search`).
  static Future<Map<String, dynamic>> search(
    String query, {
    int page = 1,
    int limit = 24,
    String sort = 'popular',
    String? brand,
    String? color,
    String? collection,
    double? priceFrom,
    double? priceTo,
    String stock = 'all',
    int? categoryId,
  }) async {
    final params = <String, String>{
      'q': query,
      'page': page.toString(),
      'limit': limit.toString(),
    };

    if (sort != 'popular') params['sort'] = sort;
    if (brand != null) params['brand'] = brand;
    if (color != null && color.isNotEmpty) params['color'] = color;
    if (collection != null && collection.isNotEmpty) {
      params['collection'] = collection;
    }
    if (priceFrom != null) params['price_from'] = priceFrom.toString();
    if (priceTo != null) params['price_to'] = priceTo.toString();
    // Цена фильтра — в валюте пользователя (сервер конвертирует в RUB).
    if (priceFrom != null || priceTo != null) params['price_in'] = 'user';
    if (stock != 'all') params['stock'] = stock;
    if (categoryId != null) params['category'] = categoryId.toString();

    final queryString = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');

    final result = await ApiService.get('/api/search?$queryString');

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'search("$query") failed: ${result.errorOrNull?.message}',
      );
      return {
        'products': <Map<String, dynamic>>[],
        'total': 0,
        'badges': <dynamic>[],
      };
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      return {
        'products': <Map<String, dynamic>>[],
        'total': 0,
        'badges': <dynamic>[],
      };
    }

    // DEBUG: что реально в сыром ответе
    final prods = data['products'];
    if (prods is List) {
      for (final p in prods.take(3)) {
        if (p is Map) {
          AppLogger.warning(
            'SearchService',
            'RAW ${p['slug']} price=${p['price']} '
                'card_price=${p['card_price']}',
          );
        }
      }
    }

    return Map<String, dynamic>.from(data);
  }

  /// Подсказки (`/api/search/suggestions`).
  static Future<Map<String, dynamic>> getSuggestions(
    String query, {
    String? brand,
  }) async {
    final params = <String, String>{'q': query};
    if (brand != null && brand.isNotEmpty) {
      params['brand'] = brand;
    }

    final queryString = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');

    final result = await ApiService.get('/api/search/suggestions?$queryString');

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'suggestions("$query") failed: ${result.errorOrNull?.message}',
      );
      return {
        'popular': <Map<String, dynamic>>[],
        'history': <String>[],
        'suggestions': <Map<String, dynamic>>[],
      };
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      return {
        'popular': <Map<String, dynamic>>[],
        'history': <String>[],
        'suggestions': <Map<String, dynamic>>[],
      };
    }

    return Map<String, dynamic>.from(data);
  }
}
