// lib/services/service_service.dart
import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Сервисные заявки (курьер, цены, магазины).
class ServiceService {
  static Map<String, dynamic>? _cachedPrices;
  static DateTime? _cacheTime;
  static const _cacheTtl = Duration(minutes: 10);

  /// 🔥 Единый источник цен на услуги сервисного центра
  /// Кэшируется на 10 минут
  static Future<Result<Map<String, dynamic>>> getPrices() async {
    // Возвращаем кэш, если свежий
    if (_cachedPrices != null && _cacheTime != null) {
      if (DateTime.now().difference(_cacheTime!) < _cacheTtl) {
        return Result.success(_cachedPrices!);
      }
    }

    final result = await ApiService.get('/api/service/prices');

    if (result.isFailure) {
      // Возвращаем кэш, если есть (даже устаревший)
      if (_cachedPrices != null) {
        return Result.success(_cachedPrices!);
      }
      return Result.failure(result.errorOrNull!);
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      if (_cachedPrices != null) {
        return Result.success(_cachedPrices!);
      }
      return const Result.failure(ServerError('Некорректный ответ API'));
    }

    _cachedPrices = Map<String, dynamic>.from(data);
    _cacheTime = DateTime.now();

    return Result.success(_cachedPrices!);
  }

  /// Сбросить кэш (например, при pull-to-refresh)
  static void clearPricesCache() {
    _cachedPrices = null;
    _cacheTime = null;
  }

  /// Отправляет заявку на курьера (POST /api/service/courier-request).
  static Future<Result<Map<String, dynamic>>> submitCourierRequest({
    required String address,
    required String date,
    required String time,
    required String items,
    String apartment = '',
    String floor = '',
    String entrance = '',
    String doorphone = '',
    String comment = '',
    String region = '',
  }) async {
    return ApiService.post('/api/service/courier-request', {
      'address': address,
      'date': date,
      'time': time,
      'items': items,
      'region': region,
      // SSOT: детали адреса (единый CourierAddressScreen) — расширение API.
      'apartment': apartment,
      'floor': floor,
      'entrance': entrance,
      'doorphone': doorphone,
      'comment': comment,
    });
  }
}
