// lib/providers/banner_provider.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/banner.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:material_ui/material_ui.dart';

/// Баннеры (главная/профиль).
class BannerProvider extends ChangeNotifier {
  static const _logTag = 'BannerProvider';

  List<BannerItem> _banners = [];
  bool _isLoading = false;
  bool _isLoaded = false;
  DateTime? _lastLoadTime;
  static const _cacheDuration = Duration(minutes: 30);

  /// Баннеры.
  List<BannerItem> get banners => _banners;

  /// Загрузка.
  bool get isLoading => _isLoading;

  /// Загружено.
  bool get isLoaded => _isLoaded;

  /// Есть баннеры.
  bool get hasBanners => _banners.isNotEmpty;

  bool get _isCacheExpired {
    if (_lastLoadTime == null) return true;
    return DateTime.now().difference(_lastLoadTime!) > _cacheDuration;
  }

  /// Установить баннеры из init.
  void setFromInit(List<Map<String, dynamic>> bannersData) {
    _banners = bannersData.map(BannerItem.fromJson).toList();
    _isLoaded = true;
    _lastLoadTime = DateTime.now();
    notifyListeners();
  }

  /// Загрузить баннеры (forceRefresh).
  Future<void> loadBanners({bool forceRefresh = false}) async {
    if (_isLoaded &&
        !forceRefresh &&
        !_isLoading &&
        _banners.isNotEmpty &&
        !_isCacheExpired) {
      return;
    }

    if (_isLoading) return;

    _isLoading = true;
    notifyListeners();

    final result = await ApiService.get(
      '/api/banners/home',
      forceRefresh: forceRefresh,
    );

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadBanners failed: ${result.errorOrNull?.message}',
      );
    } else {
      final data = result.valueOrNull?['data'];
      if (data is Map) {
        final bannersList = (data['banners'] as List<dynamic>?) ?? const [];
        _banners = bannersList
            .whereType<Map<String, dynamic>>()
            .map(BannerItem.fromJson)
            .toList();
        _lastLoadTime = DateTime.now();
        _isLoaded = true;
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Обновить (refresh).
  Future<void> refresh() async {
    await loadBanners(forceRefresh: true);
  }
}
