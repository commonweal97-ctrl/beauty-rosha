import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/services/api_service.dart';
// lib/providers/favorite_brands_provider.dart
import 'package:material_ui/material_ui.dart';

/// Избранные бренды (state: map id→bool, loading, count).
class FavoriteBrandsProvider extends ChangeNotifier {
  static const _logTag = 'FavoriteBrandsProvider';

  final Map<int, bool> _favorites = {};
  final Set<int> _loading = {}; // бренды в процессе лайка
  int _count = 0;

  /// Карта избранных.
  Map<int, bool> get favorites => _favorites;

  /// Загружаемые бренды.
  Set<int> get loading => _loading;

  /// Количество.
  int get count => _count;

  /// В избранном ли бренд.
  bool isFavorite(int brandId) => _favorites[brandId] ?? false;

  /// Загружается ли.
  bool isLoading(int brandId) => _loading.contains(brandId);

  /// Начальный счётчик.
  void setInitialCount(int count) {
    _count = count;
    notifyListeners();
  }

  /// Загрузить количество.
  Future<void> loadCount() async {
    _count = await ApiService.getFavoriteBrandsCount();
    notifyListeners();
  }

  /// Пакетная проверка.
  Future<void> checkBatch(List<int> brandIds) async {
    if (brandIds.isEmpty) return;

    final result = await ApiService.checkFavoriteBrandsBatch(brandIds);

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'checkBatch failed: ${result.errorOrNull?.message}',
      );
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return;

    data.forEach((key, value) {
      final id = int.tryParse(key.toString());
      if (id != null) {
        _favorites[id] = value == true;
      }
    });

    notifyListeners();
  }

  /// Переключить избранное (деньги: бренд).
  Future<void> toggle(int brandId) async {
    if (brandId <= 0 || _loading.contains(brandId)) return;

    _loading.add(brandId);
    notifyListeners();

    try {
      final result = await ApiService.toggleFavoriteBrand(brandId);

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'toggle($brandId) failed: ${result.errorOrNull?.message}',
        );
      } else {
        final data = result.valueOrNull?['data'];
        if (data is Map) {
          _favorites[brandId] =
              asBool(asMap(data)?['is_favorite']) ??
              !(_favorites[brandId] ?? false);
          _count = asInt(asMap(data)?['count']) ?? _count;
        }
      }
    } finally {
      _loading.remove(brandId);
      notifyListeners();
    }
  }
}
