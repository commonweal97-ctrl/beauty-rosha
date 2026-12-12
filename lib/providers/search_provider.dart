// lib/providers/search_provider.dart
//
// SearchProvider — единый стейт для поиска (Ozon-уровень).
//
// Используется в CatalogScreen (встроенная строка поиска) и на главной
// (app_header). Отдельный SearchScreen больше не нужен — поиск встроен.

import 'dart:async';
import 'package:flutter/material.dart';

import '../core/app_logger.dart';
import '../models/product.dart';
import '../services/search_service.dart';

class SearchProvider extends ChangeNotifier {
  static const _logTag = 'SearchProvider';

  // === Состояние ===
  bool _isSearching = false;
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  String _query = '';
  // Ozon-fix: фильтры поиска (симметрично каталогу).
  String? _color;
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

  SearchProvider() {
    // Ozon-fix: загрузить «Часто ищут» (popular/history) сразу.
    _loadInitialData();
  }

  // === Геттеры ===
  bool get isSearching => _isSearching;
  bool get isLoading => _isLoading;
  bool get hasMore => _hasMore;
  int get page => _page;
  String get query => _query;
  List<Product> get products => _products;
  int get total => _total;
  List<dynamic> get suggestions => _suggestions;
  List<String> get history => _history;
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
        _suggestions = data['suggestions'] ?? [];
        _history = List<String>.from(data['history'] ?? []);
        _popular = data['popular'] ?? [];
        notifyListeners();
      }
    });
  }

  /// Загрузка популярных запросов/истории (при открытии).
  Future<void> _loadInitialData() async {
    try {
      final data = await SearchService.getSuggestions('');
      _popular = data['popular'] ?? [];
      _history = List<String>.from(data['history'] ?? []);
      notifyListeners();
    } catch (e) {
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
  String? get color => _color;
  String get stock => _stock;
  String? get brand => _brand;
  String? get priceFrom => _priceFrom;
  String? get priceTo => _priceTo;
  bool get hasAnyFilter =>
      _color != null ||
      _stock != 'all' ||
      _brand != null ||
      _priceFrom != null ||
      _priceTo != null;

  void setColor(String? v) {
    _color = v;
    _page = 1;
    _search();
    notifyListeners();
  }

  void setStock(String v) {
    _stock = v;
    _page = 1;
    _search();
    notifyListeners();
  }

  String get sort => _sort;
  void setSort(String v) {
    _sort = v;
    _page = 1;
    _search();
    notifyListeners();
  }

  void setBrand(String? v) {
    _brand = v;
    _page = 1;
    _search();
    notifyListeners();
  }

  void setPrice(String? from, String? to) {
    _priceFrom = from;
    _priceTo = to;
    _page = 1;
    _search();
    notifyListeners();
  }

  void applyFilters({
    String? color,
    String? stock,
    String? brand,
    String? priceFrom,
    String? priceTo,
  }) {
    _color = color;
    if (stock != null) _stock = stock;
    _brand = brand;
    _priceFrom = priceFrom;
    _priceTo = priceTo;
    _page = 1;
    _search();
    notifyListeners();
  }

  void resetFilters() {
    _color = null;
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
        priceFrom: _priceFrom != null && _priceFrom!.isNotEmpty
            ? double.tryParse(_priceFrom!)
            : null,
        priceTo: _priceTo != null && _priceTo!.isNotEmpty
            ? double.tryParse(_priceTo!)
            : null,
        stock: _stock,
        sort: _sort,
      );
      final productsRaw = data['products'];
      final products = productsRaw is List
          ? productsRaw
                .whereType<Map>()
                .map((p) => Product.fromJson(Map<String, dynamic>.from(p)))
                .toList()
          : <Product>[];
      _products = products;
      _total = (data['total'] ?? 0) as int;
      _hasMore = _products.length < _total;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      AppLogger.warning(_logTag, 'search failed: $e');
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
