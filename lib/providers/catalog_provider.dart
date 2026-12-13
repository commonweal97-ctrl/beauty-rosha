// lib/providers/catalog_provider.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/brand.dart';
import 'package:beauty_rosha/models/category.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/services/catalog_service.dart';
import 'package:beauty_rosha/services/search_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Провайдер каталога: категории/бренды/товары, фильтры, пагинация.
class CatalogProvider extends ChangeNotifier {
  static const _logTag = 'CatalogProvider';

  List<Product> _products = [];
  double _minPrice = 0;
  double _maxPrice = 0;
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 1;
  int _total = 0;
  String? _error;

  int? _categoryId;
  String? _brand;
  String? _searchQuery;
  String? _color;
  String _sort = 'popular';
  double? _priceFrom;
  double? _priceTo;
  String _stock = 'in_stock';

  List<String> _brands = [];
  List<Brand> _brandsList = [];
  List<Category> _categories = [];
  List<Category> _subcategories = [];
  List<Map<String, dynamic>> _badges = [];

  String _categoryName = 'Каталог';

  /// Товары каталога.
  List<Product> get products => _products;

  /// Мин. цена (фильтр).
  double get minPrice => _minPrice;

  /// Макс. цена (фильтр).
  double get maxPrice => _maxPrice;

  /// Загрузка.
  bool get isLoading => _isLoading;

  /// Есть ещё (пагинация).
  bool get hasMore => _hasMore;

  /// Всего товаров.
  int get total => _total;

  /// Ошибка загрузки.
  String? get error => _error;

  /// Фильтр: категория.
  int? get categoryId => _categoryId;

  /// Фильтр: бренд.
  String? get brand => _brand;

  /// Фильтр: цвет.
  String? get color => _color;

  /// Сортировка.
  String get sort => _sort;

  /// Фильтр: цена от.
  double? get priceFrom => _priceFrom;

  /// Фильтр: цена до.
  double? get priceTo => _priceTo;

  /// Фильтр: наличие.
  String get stock => _stock;

  /// Бренды (slug).
  List<String> get brands => _brands;

  /// Бренды (объекты).
  List<Brand> get brandsList => _brandsList;

  /// Категории.
  List<Category> get categories => _categories;

  /// Подкатегории.
  List<Category> get subcategories => _subcategories;

  /// Бейджи (Новинка/Хит).
  List<Map<String, dynamic>> get badges => _badges;

  /// Название категории (заголовок).
  String get categoryName => _categoryName;

  /// Загрузить категории.
  Future<void> loadCategories() async {
    _categories = await CatalogService.getCategories(brand: _brand);
    notifyListeners();
  }

  /// Загрузить бренды.
  Future<void> loadBrands() async {
    _brands = await CatalogService.getBrands(categoryId: _categoryId);
    _brandsList = await CatalogService.getBrandsList(categoryId: _categoryId);
    notifyListeners();
  }

  /// Загрузить подкатегории (parentId).
  Future<void> loadSubcategories(int parentId) async {
    _subcategories = await CatalogService.getSubcategories(parentId);
    notifyListeners();
  }

  /// Загрузить каталог с параметрами (фильтры/сортировка).
  Future<void> loadWithParams(
    BuildContext context, {
    int? categoryId,
    String? brand,
    String? q,
  }) async {
    _isLoading = false;
    _categoryId = categoryId;
    _brand = brand;
    _searchQuery = q; // 🔥 СОХРАНЯЕМ ПОИСКОВЫЙ ЗАПРОС
    _currentPage = 1;
    _hasMore = true;
    _products = [];
    _subcategories = [];
    _error = null;

    notifyListeners();

    await loadCategories();

    if (!context.mounted) return;

    if (categoryId != null) {
      final cat = _categories.where((c) => c.id == categoryId).toList();
      _categoryName = cat.isNotEmpty ? cat.first.name : 'Каталог';
    } else if (brand != null) {
      if (_categoryId == null) {
        _categoryName = brand;
      }
    } else {
      _categoryName = 'Каталог';
    }
    notifyListeners();

    await loadProducts(context, refresh: true);
    await loadBrands();
  }

  /// 🔥 Префетч первых 6 карточек для мгновенного показа.
  void _precacheFirstImages(BuildContext context) {
    if (!context.mounted) return;
    if (_products.isEmpty) return;

    final first = _products.take(15).toList();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final p in first) {
        final url = p.imageUrlCard;
        if (url.isNotEmpty) {
          precacheImage(
            CachedNetworkImageProvider(url),
            context,
          ).catchError((_) {});
        }
      }
    });
  }

  /// Загрузить товары (пагинация).
  Future<void> loadProducts(
    BuildContext context, {
    bool refresh = false,
  }) async {
    if (_isLoading) return;
    if (!refresh && !_hasMore) return;

    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
      _products = [];
      _error = null;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // 🔥 Выбор: поиск или каталог
      if (_searchQuery != null && _searchQuery!.isNotEmpty) {
        // Используем SearchService (возвращает Map, приводим к CatalogResult)
        final searchResult = await SearchService.search(
          _searchQuery!,
          page: _currentPage,
          brand: _brand,
          color: _color,
          priceFrom: _priceFrom,
          priceTo: _priceTo,
          stock: _stock,
          categoryId: _categoryId,
        );

        // Приводим Map к CatalogResult (если SearchService возвращает Map)
        // Но SearchService.search возвращает Map<String, dynamic> —
        // нужно преобразовать
        // Проще: SearchService.search должен возвращать CatalogResult
        // (или мы приводим вручную)
        // Пока временно: если есть products — используем
        if (searchResult.containsKey('products')) {
          final products =
              (searchResult['products'] as List?)
                  ?.map((e) => Product.fromJson(e as Map<String, dynamic>))
                  .toList() ??
              <Product>[];
          _products = products;
          _minPrice = (searchResult['minPrice'] as num?)?.toDouble() ?? 0;
          _maxPrice = (searchResult['maxPrice'] as num?)?.toDouble() ?? 0;
          _badges =
              (searchResult['badges'] as List?)
                  ?.map((e) => Map<String, dynamic>.from(e as Map))
                  .toList() ??
              <Map<String, dynamic>>[];
          _total = (searchResult['total'] as num?)?.toInt() ?? _products.length;
          _hasMore = _products.length >= 24 && _products.length < _total;
        }
      } else {
        // Обычный каталог
        final result = await CatalogService.getProducts(
          page: _currentPage,
          categoryId: _categoryId,
          brand: _brand,
          color: _color,
          sort: _sort,
          priceFrom: _priceFrom,
          priceTo: _priceTo,
          stock: _stock,
        );

        if (refresh) {
          _products = result.products;
          _minPrice = result.minPrice;
          _maxPrice = result.maxPrice;
          _badges = result.badges;
        } else {
          final existingIds = _products.map((p) => p.id).toSet();
          final newProducts = result.products
              .where((p) => !existingIds.contains(p.id))
              .toList();

          _products.addAll(newProducts);
          _badges.addAll(result.badges);
        }

        _total = result.total;
        _hasMore = result.products.length >= 24 && _products.length < _total;
      }

      _applyBadges();

      // 🔥 Префетч первых 6 карточек (быстрое появление)
      if (context.mounted) {
        _precacheFirstImages(context);
      }

      // _total и _hasMore устанавливаются внутри веток (каталог/поиск)
      if (_hasMore) _currentPage++;

      if (context.mounted) {
        final ids = _products.map((p) => p.id).toList();
        if (ids.isNotEmpty) {
          try {
            unawaited(
              Provider.of<WishlistProvider>(
                context,
                listen: false,
              ).checkBatch(ids),
            );
          } on Exception catch (e) {
            AppLogger.warning(_logTag, 'checkBatch failed', e);
          }
        }
      }
    } on Exception catch (e, st) {
      _error = e.toString();
      AppLogger.error(_logTag, 'loadProducts failed', e, st);
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Обновить товары (pull-to-refresh).
  Future<void> refreshProducts() async {
    _currentPage = 1;
    _hasMore = true;
    _products = [];

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await CatalogService.getProducts(
        page: _currentPage,
        categoryId: _categoryId,
        brand: _brand,
        sort: _sort,
        priceFrom: _priceFrom,
        priceTo: _priceTo,
        stock: _stock,
      );

      _products = result.products;
      _badges = result.badges;

      _applyBadges();

      _total = result.total;
      _hasMore = result.products.length >= 24 && _products.length < _total;
      if (_hasMore) _currentPage++;
    } on Exception catch (e, st) {
      _error = e.toString();
      AppLogger.error(_logTag, 'refreshProducts failed', e, st);
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Применяет badges к продуктам по `product_id`.
  void _applyBadges() {
    final badgesMap = <int, String>{};
    for (final b in _badges) {
      final pid = b['product_id'];
      if (pid is int) {
        badgesMap[pid] = (b['text'] ?? b['title'] ?? '').toString();
      }
    }
    for (final product in _products) {
      product.badge = badgesMap[product.id];
    }
  }

  /// Фильтр: категория.
  void setCategory(int? categoryId) {
    if (_categoryId == categoryId) return;
    _categoryId = categoryId;
    _subcategories = [];
    _products = [];
    _isLoading = false;
    _hasMore = true;
    _currentPage = 1;
    loadBrands();
    notifyListeners();
  }

  /// Фильтр: цвет.
  void setColor(String? c) {
    _color = c;
    notifyListeners();
  }

  /// Фильтр: бренд.
  void setBrand(String? brand) {
    if (_brand == brand) return;
    _brand = brand;
    loadCategories();
    notifyListeners();
  }

  /// Сортировка.
  void setSort(String sort) {
    if (_sort == sort) return;
    _sort = sort;
    notifyListeners();
  }

  /// Фильтр: цена (from..to).
  void setPriceRange(double? from, double? to) {
    if (_priceFrom == from && _priceTo == to) return;
    _priceFrom = from;
    _priceTo = to;
    notifyListeners();
  }

  /// Фильтр: наличие.
  void setStock(String stock) {
    if (_stock == stock) return;
    _stock = stock;
    notifyListeners();
  }

  /// Сбросить фильтры.
  void resetFilters() {
    _categoryId = null;
    _brand = null;
    _sort = 'popular';
    _priceFrom = null;
    _priceTo = null;
    _stock = 'in_stock';
    _subcategories = [];
    _categoryName = 'Каталог';
    notifyListeners();
  }

  /// Обновить (refresh) каталог.
  Future<void> refresh(BuildContext context) =>
      loadProducts(context, refresh: true);
}
