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
  String _region = '';
  bool _loaded = false;
  bool _disposed = false;
  int _freeDeliveryThreshold = 5000;
  int _ozonThreshold = 0;
  int _otherThreshold = 0;
  double? _cityLat;
  double? _cityLng;
  String? _deliveryEstimate;
  DeliveryEstimate? _deliveryInfo;
  List<String> _deliveryMethods = const [];
  DeliveryProgress? _deliveryProgress;
  String _courierUnavailableMessage = '';

  /// Текущий город.
  String get city => _city;

  /// Страна.
  String get country => _country;

  /// Регион (район/область) — для неоднозначных городов (Отрадное).
  String get region => _region;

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

  /// Доступные способы доставки (SSOT с сервера: pickup-store/pickup-point/courier).
  /// Пусто — старый сервер / ещё не загружено → fallback на клиентскую логику.
  List<String> get deliveryMethods => _deliveryMethods;

  /// Прогресс до бесплатной доставки
  /// (SSOT с сервера: estimate.delivery_progress).
  /// null — старый сервер / ещё не загружено → fallback на клиентскую логику.
  DeliveryProgress? get deliveryProgress => _deliveryProgress;

  /// SSOT: текст «курьер недоступен» (с сервера, /api/pickup/estimate).
  String get courierUnavailableMessage => _courierUnavailableMessage;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  /// Установить город/страну из init.
  void setFromInit(String city, String country, {String region = ''}) {
    _city = city;
    _country = country;
    _courierUnavailableMessage = '';
    _region = region;
    _loaded = true;
    _safeNotify();
    _loadDeliveryInfo();
  }

  Future<void> _loadDeliveryInfo() async {
    final result = await ApiService.get(
      '/api/pickup/estimate?city=$_city&region=${Uri.encodeComponent(_region)}',
    );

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
    _deliveryMethods =
        (data['delivery_methods'] as List<dynamic>?)
            ?.map((p) => p.toString())
            .toList() ??
        const [];
    _courierUnavailableMessage =
        (data['courier_unavailable_message'] as String?) ?? '';
    _deliveryProgress = data['delivery_progress'] is Map<String, dynamic>
        ? DeliveryProgress.fromJson(
            data['delivery_progress'] as Map<String, dynamic>,
          )
        : null;
    _deliveryInfo = DeliveryEstimate(
      title: (data['title'] as String?) ?? '',
      subtitle: (data['subtitle'] as String?) ?? '',
      city: _city,
      providers:
          (data['providers'] as List<dynamic>?)
              ?.map((p) => p.toString())
              .toList() ??
          [],
      methods: _deliveryMethods,
      progress: _deliveryProgress,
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
    // SSOT: setCity пишет guest_* — loadCity читает их же
    // (fallback — старые city/country).
    // region — только из prefs (app-init его не отдаёт);
    // иначе estimate уходит без региона → Хабаровск
    // для «село Отрадное» (неоднозначное имя).
    final savedCity = prefs.getString('guest_city') ?? prefs.getString('city');
    final savedCountry =
        prefs.getString('guest_country') ?? prefs.getString('country');
    final savedRegion = prefs.getString('guest_region') ?? '';

    AppLogger.info(
      _logTag,
      'loadCity prefs: city="$savedCity" country="$savedCountry" '
      'region="$savedRegion"',
    );
    if (savedCity != null && savedCity.isNotEmpty) {
      _city = savedCity;
      _country = savedCountry ?? 'Россия';
      _region = savedRegion;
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
  Future<void> setCity(
    String city,
    String country, {
    String region = '',
  }) async {
    AppLogger.info(
      _logTag,
      'setCity("$city", "$country", region: "$region") '
      'current=("$_city", "$_country", "$_region")',
    );
    // SSOT: не затирать region пустым при том же городе.
    // Перевыбор «село Отрадное» из пикера приходит с region="" (популярные /
    // повторный тап) — если город тот же, сохраняем текущий region
    // (Брянский район), иначе estimate уходит без региона → Хабаровск.
    final effectiveRegion = region.isNotEmpty
        ? region
        : (city == _city ? _region : '');
    if (_city == city && _country == country && _region == effectiveRegion) {
      AppLogger.info(_logTag, 'setCity: same city/region — skip');
      return;
    }

    _city = city;
    _country = country;
    _region = effectiveRegion;

    // Сохраняем локально
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('guest_city', city);
    await prefs.setString('guest_country', country);
    await prefs.setString('guest_region', region);

    // Отправляем на сервер
    AppLogger.info(
      _logTag,
      'setCity -> POST /api/city/save city="$city" country="$country" '
      'region="$effectiveRegion"',
    );
    final saveResult = await ApiService.post('/api/city/save', {
      'city': city,
      'country': country,
      'region': effectiveRegion,
    });

    if (saveResult.isFailure) {
      AppLogger.warning(
        _logTag,
        'setCity/save failed: ${saveResult.errorOrNull?.message}',
      );
    } else {
      AppLogger.info(_logTag, 'setCity/save OK: ${saveResult.valueOrNull}');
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
