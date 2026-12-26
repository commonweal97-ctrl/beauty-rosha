// lib/providers/search_provider.dart
//
// SearchProvider — единый стейт для поиска (Ozon-уровень).
//
// Используется в CatalogScreen (встроенная строка поиска) и на главной
// (app_header). Отдельный SearchScreen больше не нужен — поиск встроен.

import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/services/search_service.dart';
import 'package:material_ui/material_ui.dart';

/// Провайдер поиска: query/suggestions/history, фильтры, пагинация.
class SearchProvider extends ChangeNotifier {
  /// Создать провайдер (загрузка popular/history).
  ///
  /// [autoLoad] — false для тестов (без сети).
  SearchProvider({bool autoLoad = true}) {
    // Ozon-fix: загрузить «Часто ищут» (popular/history) сразу.
    if (autoLoad) {
      _loadInitialData();
    }
  }

  static const _logTag = 'SearchProvider';

  // === Состояние ===
  bool _isSearching = false;
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  String _query = '';
  // Ozon-fix: фильтры поиска (симметрично каталогу).
  String? _color;
  String? _collection;
  String _stock = 'in_stock'; // Ozon-fix: априори «В наличии» (как в каталоге)
  String _sort = 'popular';
  String? _brand;
  String? _priceFrom;
  String? _priceTo;

  List<Product> _products = [];
  int _total = 0;

  List<dynamic> _suggestions = [];
  List<String> _history = [];
  List<dynamic> _popular = [];

  Timer? _debounceTimer;

  // === Геттеры ===
  /// Идёт ввод (debounce).
  bool get isSearching => _isSearching;

  /// Загрузка результатов.
  bool get isLoading => _isLoading;

  /// Есть ещё (пагинация).
  bool get hasMore => _hasMore;

  /// Текущая страница.
  int get page => _page;

  /// Поисковый запрос.
  String get query => _query;

  /// Результаты поиска.
  List<Product> get products => _products;

  /// Всего результатов.
  int get total => _total;

  /// Подсказки (suggest).
  List<dynamic> get suggestions => _suggestions;

  /// История поиска.
  List<String> get history => _history;

  /// Часто ищут (popular).
  List<dynamic> get popular => _popular;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  /// При вводе — подсказки (не результаты).
  void onSearchChanged(String value) {
    _debounceTimer?.cancel();
    if (value.length < 2) {
      _loadInitialData();
      _isSearching = false;
      _suggestions = [];
      _products = [];
      _total = 0;
      notifyListeners();
      return;
    }
    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      final data = await SearchService.getSuggestions(value);
      if (!_isSearching) {
        _suggestions = (data['suggestions'] as List<dynamic>?) ?? <dynamic>[];
        _history = List<String>.from(
          (data['history'] as List<dynamic>?) ?? <dynamic>[],
        );
        _popular = (data['popular'] as List<dynamic>?) ?? <dynamic>[];
        notifyListeners();
      }
    });
  }

  /// Загрузка популярных запросов/истории (при открытии).
  Future<void> _loadInitialData() async {
    try {
      final data = await SearchService.getSuggestions('');
      _popular = (data['popular'] as List<dynamic>?) ?? <dynamic>[];
      _history = List<String>.from(
        (data['history'] as List<dynamic>?) ?? <dynamic>[],
      );
      notifyListeners();
    } on Exception catch (e) {
      AppLogger.warning(_logTag, '_loadInitialData failed: $e');
    }
  }

  /// Выполнить поиск (по Enter/тапу на подсказку).
  Future<void> performSearch(String query) async {
    if (query.length < 2) return;
    _query = query;
    _isSearching = true;
    _isLoading = true;
    _page = 1;
    _hasMore = true;
    _products = [];
    _suggestions = [];
    notifyListeners();
    await _search();
  }

  /// Сброс поиска (при «Отменить»).
  void clearSearch() {
    _query = '';
    _isSearching = false;
    _isLoading = false;
    _page = 1;
    _hasMore = true;
    _products = [];
    _total = 0;
    _suggestions = [];
    _debounceTimer?.cancel();
    notifyListeners();
  }

  /// Ozon-fix: сбросить результаты, оставить query (вернуться к подсказкам).
  /// Вызывается при фокусе на SearchBar (после результатов).
  void resetResults() {
    if (!_isSearching) return;
    _isSearching = false;
    _isLoading = false;
    _products = [];
    _total = 0;
    _page = 1;
    _hasMore = true;
    // Загрузить подсказки для текущего query.
    if (_query.isNotEmpty) {
      onSearchChanged(_query);
    } else {
      notifyListeners();
    }
  }

  // Ozon-fix: фильтры поиска.
  /// Фильтр: цвет.
  String? get color => _color;

  /// Фильтр: коллекция.
  String? get collection => _collection;

  /// Фильтр: наличие.
  String get stock => _stock;

  /// Фильтр: бренд.
  String? get brand => _brand;

  /// Фильтр: цена от.
  String? get priceFrom => _priceFrom;

  /// Фильтр: цена до.
  String? get priceTo => _priceTo;

  /// Есть активные фильтры?
  bool get hasAnyFilter =>
      _color != null ||
      _collection != null ||
      _stock != 'all' ||
      _brand != null ||
      _priceFrom != null ||
      _priceTo != null;

  /// Фильтр: цвет.
  void setColor(String? v) {
    _color = v;
    _page = 1;
    _search();
    notifyListeners();
  }

  /// Фильтр: коллекция.
  void setCollection(String? v) {
    _collection = v;
    _page = 1;
    _search();
    notifyListeners();
  }

  /// Фильтр: наличие.
  void setStock(String v) {
    _stock = v;
    _page = 1;
    _search();
    notifyListeners();
  }

  /// Сортировка.
  String get sort => _sort;

  /// Сортировка.
  void setSort(String v) {
    _sort = v;
    _page = 1;
    _search();
    notifyListeners();
  }

  /// Фильтр: бренд.
  void setBrand(String? v) {
    _brand = v;
    _page = 1;
    _search();
    notifyListeners();
  }

  /// Фильтр: цена.
  void setPrice(String? from, String? to) {
    _priceFrom = from;
    _priceTo = to;
    _page = 1;
    _search();
    notifyListeners();
  }

  /// Применить фильтры (цвет/наличие/бренд/цена).
  void applyFilters({
    String? color,
    String? collection,
    String? stock,
    String? brand,
    String? priceFrom,
    String? priceTo,
  }) {
    _color = color;
    _collection = collection;
    if (stock != null) _stock = stock;
    _brand = brand;
    _priceFrom = priceFrom;
    _priceTo = priceTo;
    _page = 1;
    _search();
    notifyListeners();
  }

  /// Сбросить фильтры.
  void resetFilters() {
    _color = null;
    _collection = null;
    _stock = 'all';
    _brand = null;
    _priceFrom = null;
    _priceTo = null;
    _page = 1;
    _search();
    notifyListeners();
  }

  Future<void> _search() async {
    try {
      final data = await SearchService.search(
        _query,
        page: _page,
        brand: _brand,
        color: _color,
        collection: _collection,
        priceFrom: _priceFrom != null && _priceFrom!.isNotEmpty
            ? double.tryParse(_priceFrom!)
            : null,
        priceTo: _priceTo != null && _priceTo!.isNotEmpty
            ? double.tryParse(_priceTo!)
            : null,
        stock: _stock,
        sort: _sort,
      ).timeout(const Duration(seconds: 15));
      final productsRaw = data['products'];
      final products = productsRaw is List
          ? productsRaw
                .whereType<Map<String, dynamic>>()
                .map(Product.fromJson)
                .toList()
          : <Product>[];
      if (_page == 1) {
        _products = products;
      } else {
        _products.addAll(products);
      }
      _total = (data['total'] ?? 0) as int;
      _hasMore = _products.length < _total;
    } on Exception catch (e) {
      // Таймаут/ошибка сети: не залипаем на бесконечном скролле.
      AppLogger.warning(_logTag, 'search failed: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Дозагрузка (пагинация).
  Future<void> loadMore() async {
    if (!_hasMore || _isLoading) return;
    _page++;
    _isLoading = true;
    notifyListeners();
    await _search();
  }
}
