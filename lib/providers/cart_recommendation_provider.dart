// lib/providers/cart_recommendation_provider.dart
import 'dart:math';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter/material.dart';

/// Рекомендации для корзины (постранично, GET /api/recommendations).
class CartRecommendationProvider extends ChangeNotifier {
  static const _logTag = 'CartRecommendationProvider';

  List<Product> _products = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  bool _isLoaded = false;
  bool _disposed = false;
  final int _seed = Random().nextInt(1000000);

  /// Загруженные товары.
  List<Product> get products => _products;

  /// Идёт загрузка.
  bool get isLoading => _isLoading;

  /// Есть ещё страницы.
  bool get hasMore => _hasMore;

  /// Первая страница загружена.
  bool get isLoaded => _isLoaded;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  /// Загружает следующую страницу рекомендаций.
  Future<void> loadRecommendations() async {
    if (_isLoading || !_hasMore) return;

    _isLoading = true;
    _safeNotify();

    // Основной запрос
    final mainResult = await ApiService.get(
      '/api/recommendations/user?page=$_page&limit=24&seed=$_seed',
      forceRefresh: _page == 1,
    );

    if (_disposed) return;

    if (mainResult.isSuccess) {
      final data = asMap(mainResult.valueOrNull?['data']);
      if (data != null) {
        _applyProductsFromData(data);
        _isLoading = false;
        _safeNotify();
        return;
      }
    } else {
      AppLogger.warning(
        _logTag,
        'recommendations failed: ${mainResult.errorOrNull?.message}, '
        'trying fallback',
      );
    }

    // Fallback: обычные товары
    final fallbackResult = await ApiService.get(
      '/api/products?page=$_page&limit=24&sort=random',
    );

    if (_disposed) return;

    if (fallbackResult.isFailure) {
      AppLogger.warning(
        _logTag,
        'fallback failed: ${fallbackResult.errorOrNull?.message}',
      );
      _isLoading = false;
      _safeNotify();
      return;
    }

    final fallbackData = asMap(fallbackResult.valueOrNull?['data']);
    if (fallbackData != null) {
      _applyProductsFromData(fallbackData);
    }

    _isLoading = false;
    _safeNotify();
  }

  void _applyProductsFromData(Map<String, dynamic> data) {
    final productsRaw = data['products'];
    final productsJson = productsRaw is List
        ? productsRaw
              .whereType<Map<String, dynamic>>()
              .map(Product.fromJson)
              .toList()
        : <Product>[];

    _products.addAll(productsJson);
    _isLoaded = true;
    _hasMore = asBool(asMap(data)?['has_more']) ?? false;
    if (_hasMore) _page++;
  }

  /// Сбрасывает состояние (продукты, пагинация).
  void reset() {
    _products = [];
    _page = 1;
    _hasMore = true;
    _isLoaded = false;
    _isLoading = false;
    _safeNotify();
  }

  /// Перезагружает с нуля (reset + load).
  Future<void> refresh() async {
    reset();
    await loadRecommendations();
  }
}
