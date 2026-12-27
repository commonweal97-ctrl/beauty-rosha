// lib/providers/recommendation_provider.dart
import 'dart:async';
import 'dart:convert';
import 'package:beauty_rosha/core/app_cache_manager.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/recommendation_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Базовый класс для всех провайдеров рекомендаций.
abstract class BaseRecommendationProvider extends ChangeNotifier {
  static const _logTag = 'Recommendations';

  List<Product> _products = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  bool _isLoaded = false;
  bool _disposed = false;

  // 🔥 Кэш первой страницы — мгновенный старт при повторном запуске
  static const int _cacheTtlSeconds =
      30; // 30 сек (сервер кэширует 5 мин в Redis)

  /// Рекомендации.
  List<Product> get products => _products;

  /// Загрузка.
  bool get isLoading => _isLoading;

  /// Есть ещё (пагинация).
  bool get hasMore => _hasMore;

  /// Загружено (данные есть).
  bool get isLoaded => _isLoaded;

  /// Каждый провайдер определяет параметры запроса.
  Map<String, dynamic> get queryParams => {};

  /// Уникальный ключ кэша для этого провайдера.
  String get _cacheKey {
    final type = queryParams['type'] ?? 'default';
    return 'rec_cache_user_$type';
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  /// Безопасное извлечение списка продуктов из data.
  List<dynamic> _extractProductsList(dynamic data) {
    if (data is List) return data;
    if (data is Map) return (data['products'] as List<dynamic>?) ?? <dynamic>[];
    return [];
  }

  /// Безопасное извлечение has_more из data.
  bool _extractHasMore(dynamic data) {
    if (data is Map) return (data['has_more'] as bool?) ?? false;
    return false;
  }

  /// Безопасное извлечение total из data.
  int _extractTotal(dynamic data) {
    if (data is Map) return (data['total'] as int?) ?? 0;
    return 0;
  }

  /// 🔥 Prefetch первых 8 картинок (card-размер) — мгновенное появление.
  /// Fire-and-forget: не блокирует UI, ошибки игнорируются.
  void _precacheFirstImages() {
    final items = _products.take(15).toList();
    AppLogger.info(_logTag, 'precaching ${items.length} images');
    final urls = [
      for (final p in items)
        if (p.imageUrlCard.isNotEmpty) p.imageUrlCard,
    ];
    if (urls.isEmpty) return;
    final cm = AppCacheManager.instance;
    for (var i = 0; i < urls.length; i++) {
      // Задержка между запросами (чтобы не было 429)
      Future<void>.delayed(Duration(milliseconds: i * 50), () {
        unawaited(
          cm.downloadFile(urls[i]).then<void>((_) {}).catchError((_) {}),
        );
      });
    }
  }

  /// Сохраняет первую страницу в кэш.
  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'ts': DateTime.now().millisecondsSinceEpoch,
        'products': _products.take(24).map((p) => p.toJson()).toList(),
      };
      await prefs.setString(_cacheKey, jsonEncode(data));
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'saveCache failed: $e');
    }
  }

  /// Загружает кэш (если свежий). Возвращает true при успехе.
  Future<bool> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return false;

      final data = jsonDecode(raw) as Map<String, dynamic>;
      final ts = (data['ts'] as num?)?.toInt() ?? 0;
      final ageSec = (DateTime.now().millisecondsSinceEpoch - ts) ~/ 1000;
      if (ageSec > _cacheTtlSeconds) {
        AppLogger.info(_logTag, 'cache expired (age=${ageSec}s)');
        return false;
      }

      final list = (data['products'] as List?) ?? [];
      if (list.isEmpty) return false;

      _products = list
          .whereType<Map<String, dynamic>>()
          .map(Product.fromJson)
          .toList();
      _isLoaded = true;
      _safeNotify();
      AppLogger.info(
        _logTag,
        'cache loaded: ${_products.length} products, age=${ageSec}s',
      );
      return true;
    } on Object catch (e) {
      AppLogger.warning(_logTag, 'loadFromCache failed: $e');
      return false;
    }
  }

  /// Загрузить рекомендации (пагинация).
  Future<void> loadRecommendations() async {
    if (_isLoading || !_hasMore) {
      AppLogger.info(
        _logTag,
        'skip loading: isLoading=$_isLoading, hasMore=$_hasMore',
      );
      return;
    }

    // 🔥 Первая страница: отдать кэш мгновенно (30 сек — переключение табов)
    if (_page == 1 && !_isLoaded) {
      await _loadFromCache();
    }

    _isLoading = true;
    _safeNotify();

    try {
      final params = {
        'page': _page.toString(),
        'limit': '24',
        ...queryParams.map((key, value) => MapEntry(key, value.toString())),
      };

      AppLogger.info(
        _logTag,
        'loading page $_page from /api/recommendations/user with params: $params',
      );

      final type = queryParams['type']?.toString();
      final page = int.tryParse(params['page']?.toString() ?? '1') ?? 1;
      final limit = int.tryParse(params['limit']?.toString() ?? '24') ?? 24;
      final result = await RecommendationService.getUserRecommendations(
        page: page,
        limit: limit,
        type: type,
      );

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'loadRecommendations failed: ${result.errorOrNull?.message}',
        );
        _hasMore = false;
      } else {
        final data = result.valueOrNull?['data'];

        if (data == null) {
          AppLogger.warning(_logTag, 'no data in response');
          _hasMore = false;
        } else {
          final productsJson = _extractProductsList(data);
          AppLogger.info(_logTag, 'loaded ${productsJson.length} products');

          if (productsJson.isEmpty) {
            AppLogger.info(_logTag, 'no products in response');
            _hasMore = false;
            _isLoading = false;
            _safeNotify();
            return;
          }

          final products = productsJson
              .map((p) => Product.fromJson(p as Map<String, dynamic>))
              .toList();

          if (_page == 1) {
            _products = products;
          } else {
            _products.addAll(products);
          }

          _isLoaded = true;

          final hasMoreFromApi = _extractHasMore(data);
          final total = _extractTotal(data);

          AppLogger.info(
            _logTag,
            'has_more=$hasMoreFromApi, total=$total, '
            'current=${_products.length}',
          );

          _hasMore = hasMoreFromApi == true || productsJson.length >= 24;
          if (_hasMore) _page++;

          // 🔥 Первая страница — в кэш + precache картинок
          if (_page == 2) {
            await _saveCache();
            _precacheFirstImages();
          }

          AppLogger.info(_logTag, 'next page: $_page, hasMore: $_hasMore');
        }
      }
    } on Object catch (e, st) {
      AppLogger.error(_logTag, 'loadRecommendations unexpected error', e, st);
      _hasMore = false;
    }

    _isLoading = false;
    _safeNotify();
  }

  /// Загрузить похожие на product.
  Future<List<Product>> loadSimilarProducts(int productId) async {
    try {
      AppLogger.info(_logTag, 'loading similar for product $productId');

      final result = await RecommendationService.getProductRecommendations(
        productId,
      );

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'loadSimilarProducts($productId) failed: '
          '${result.errorOrNull?.message}',
        );
        return [];
      }

      final data = result.valueOrNull?['data'];
      if (data == null) return [];

      final productsJson = _extractProductsList(data);
      AppLogger.info(_logTag, 'loaded ${productsJson.length} similar products');

      if (productsJson.isEmpty) return [];

      final products = productsJson
          .map((p) => Product.fromJson(p as Map<String, dynamic>))
          .toList();

      return products;
    } on Object catch (e, st) {
      AppLogger.error(
        _logTag,
        'loadSimilarProducts($productId) unexpected error',
        e,
        st,
      );
      return [];
    }
  }

  /// Сбросить.
  void reset() {
    AppLogger.info(_logTag, 'resetting provider state');
    _products = [];
    _page = 1;
    _hasMore = true;
    _isLoaded = false;
    _isLoading = false;
    // 🔥 Кэш сбрасываем — рекомендации персональные
    SharedPreferences.getInstance().then((p) => p.remove(_cacheKey));
    _safeNotify();
  }

  /// Обновить (pull-to-refresh).
  Future<void> refresh() async {
    AppLogger.info(_logTag, 'refreshing recommendations');
    // Сбросить GET-кэш ApiService, иначе pull-to-refresh вернёт старый ответ.
    ApiService.invalidateCache(prefix: '/api/recommendations/');
    reset();
    await loadRecommendations();
  }
}

/// Провайдер для главной страницы.
class HomeRecommendationProvider extends BaseRecommendationProvider {
  @override
  Map<String, dynamic> get queryParams => {'type': 'home'};
}

/// Провайдер для профиля.
class ProfileRecommendationProvider extends BaseRecommendationProvider {
  @override
  Map<String, dynamic> get queryParams => {'type': 'profile'};
}

/// Провайдер для корзины.
class CartRecommendationProvider extends BaseRecommendationProvider {
  @override
  Map<String, dynamic> get queryParams => {'type': 'cart'};
}
