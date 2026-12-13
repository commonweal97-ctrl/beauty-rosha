// lib/providers/city_provider.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Провайдер города/доставки: city, пороги, DeliveryEstimate.
class CityProvider extends ChangeNotifier {
  static const _logTag = 'CityProvider';

  String _city = ApiConfig.defaultCity;
  String _country = 'Россия';
  bool _loaded = false;
  bool _disposed = false;
  int _freeDeliveryThreshold = 5000;
  int _ozonThreshold = 0;
  int _otherThreshold = 0;
  double? _cityLat;
  double? _cityLng;
  String? _deliveryEstimate;
  DeliveryEstimate? _deliveryInfo;

  /// Текущий город.
  String get city => _city;

  /// Страна.
  String get country => _country;

  /// Загружен.
  bool get loaded => _loaded;

  /// Порог бесплатной доставки (RUB).
  int get freeDeliveryThreshold => _freeDeliveryThreshold;

  /// Порог Ozon (RUB).
  int get ozonThreshold => _ozonThreshold;

  /// Порог других провайдеров (RUB).
  int get otherThreshold => _otherThreshold;

  /// Широта города.
  double? get cityLat => _cityLat;

  /// Долгота города.
  double? get cityLng => _cityLng;

  /// Оценка доставки (текст).
  String? get deliveryEstimate => _deliveryEstimate;

  /// Инфо о доставке.
  DeliveryEstimate? get deliveryInfo => _deliveryInfo;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  /// Установить город/страну из init.
  void setFromInit(String city, String country) {
    _city = city;
    _country = country;
    _loaded = true;
    _safeNotify();
    _loadDeliveryInfo();
  }

  Future<void> _loadDeliveryInfo() async {
    final result = await ApiService.get('/api/pickup/estimate?city=$_city');

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadDeliveryInfo("$_city") failed: '
        '${result.errorOrNull?.message}',
      );
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return;

    _freeDeliveryThreshold = (data['free_threshold'] ?? 5000) as int;
    _ozonThreshold = (data['ozon_threshold'] ?? 0) as int;
    _otherThreshold = (data['other_threshold'] ?? 0) as int;
    _cityLat = (data['city_lat'] as num?)?.toDouble();
    _cityLng = (data['city_lng'] as num?)?.toDouble();
    _deliveryEstimate = data['title'] as String?;
    _deliveryInfo = DeliveryEstimate(
      title: (data['title'] as String?) ?? '',
      subtitle: (data['subtitle'] as String?) ?? '',
      city: _city,
      providers:
          (data['providers'] as List<dynamic>?)
              ?.map((p) => p.toString())
              .toList() ??
          [],
    );
    _safeNotify();
  }

  /// Загрузить информацию о доставке.
  Future<void> loadDeliveryInfo() async {
    await _loadDeliveryInfo();
  }

  /// Загрузить город (prefs/сервер).
  Future<void> loadCity() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCity = prefs.getString('city');
    final savedCountry = prefs.getString('country');

    if (savedCity != null && savedCity.isNotEmpty) {
      _city = savedCity;
      _country = savedCountry ?? 'Россия';
    }

    final result = await ApiService.get('/api/city/get');

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadCity failed: ${result.errorOrNull?.message}',
      );
    } else {
      final data = result.valueOrNull?['data'];
      if (data is Map) {
        final serverCity = data['city'] as String?;
        final serverCountry = data['country'] as String?;

        if (serverCity != null && serverCity.isNotEmpty) {
          if (savedCity == null || savedCity.isEmpty) {
            _city = serverCity;
            _country = serverCountry ?? 'Россия';
            await prefs.setString('city', _city);
            await prefs.setString('country', _country);
          } else if (serverCity != savedCity) {
            if (serverCity != ApiConfig.defaultCity ||
                savedCity == ApiConfig.defaultCity) {
              _city = serverCity;
              _country = serverCountry ?? 'Россия';
              await prefs.setString('city', _city);
              await prefs.setString('country', _country);
            }
          }
        }
      }
    }

    _loaded = true;
    _safeNotify();

    await _loadDeliveryInfo();
  }

  /// Установить город (API + prefs).
  Future<void> setCity(String city, String country) async {
    if (_city == city && _country == country) return;

    _city = city;
    _country = country;

    // Сохраняем локально
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('guest_city', city);
    await prefs.setString('guest_country', country);

    // Отправляем на сервер
    final saveResult = await ApiService.post('/api/city/save', {
      'city': city,
      'country': country,
    });

    if (saveResult.isFailure) {
      AppLogger.warning(
        _logTag,
        'setCity/save failed: ${saveResult.errorOrNull?.message}',
      );
    }

    // Сбрасываем ПВЗ при смене города
    final deselectResult = await ApiService.post('/api/pickup/deselect', {
      'keep_method': true,
    });

    if (deselectResult.isFailure) {
      AppLogger.warning(
        _logTag,
        'setCity/deselect failed: ${deselectResult.errorOrNull?.message}',
      );
    }

    // Перезагружаем порог для нового города
    await _loadDeliveryInfo();

    notifyListeners();
  }

  /// Синхронизировать с сервером.
  Future<void> syncWithServer() async {
    final result = await ApiService.get('/api/city/get');

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'syncWithServer failed: ${result.errorOrNull?.message}',
      );
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return;

    final serverCity = data['city'] as String?;
    final serverCountry = data['country'] as String?;

    if (serverCity == null || serverCity.isEmpty || serverCity == _city) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    _city = serverCity;
    _country = serverCountry ?? 'Россия';
    await prefs.setString('city', _city);
    await prefs.setString('country', _country);
    _safeNotify();

    await _loadDeliveryInfo();
  }
}
