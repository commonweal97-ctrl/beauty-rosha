// lib/services/geolocation_service.dart
//
// Профессиональный сервис геолокации.
// Использует getPositionStream для ожидания GPS-фикса,
// отбрасывает неточные позиции (accuracy > minAccuracy),
// возвращает лучшую за timeout.

import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:geolocator/geolocator.dart';

/// Абстракция платформенного Geolocator (DI-seam для тестов).
/// Абстракция платформенного Geolocator (DI-seam для тестов).
abstract class GeolocationClient {
  /// Включена ли служба геолокации.
  Future<bool> isServiceEnabled();

  /// Текущее разрешение.
  Future<LocationPermission> checkPermission();

  /// Запросить разрешение.
  Future<LocationPermission> requestPermission();

  /// Поток позиций.
  Stream<Position> getPositionStream({required LocationAccuracy accuracy});
}

class _RealGeolocationClient implements GeolocationClient {
  const _RealGeolocationClient();
  @override
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();
  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();
  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();
  @override
  Stream<Position> getPositionStream({required LocationAccuracy accuracy}) =>
      Geolocator.getPositionStream(
        locationSettings: LocationSettings(accuracy: accuracy),
      );
}

/// Геолокация (определение города, разрешения).
class GeolocationService {
  static GeolocationClient _client = const _RealGeolocationClient();

  /// DI-seam: подменить клиент (тесты).
  // ignore: use_setters_to_change_properties — static setter нельзя в Dart
  static void setClient(GeolocationClient client) {
    _client = client;
  }

  /// Сбросить к реальному Geolocator.
  static void resetClient() {
    _client = const _RealGeolocationClient();
  }

  static const _logTag = 'GeolocationService';

  /// Получить точную позицию.
  ///
  /// Слушает поток позиций, отбрасывает всё с accuracy > [minAccuracy],
  /// возвращает первую подходящую. Если за [timeout] не нашли —
  /// возвращает лучшую из полученных (может быть неточной).
  ///
  /// Возвращает null если:
  ///  - служба геолокации выключена
  ///  - разрешение не выдано / заблокировано
  ///  - не получили ни одной позиции за timeout
  static Future<Position?> getAccuratePosition({
    Duration timeout = const Duration(seconds: 15),
    double minAccuracy = 50.0,
    LocationAccuracy accuracy = LocationAccuracy.best,
  }) async {
    // 1. Проверка службы геолокации
    if (!await _client.isServiceEnabled()) {
      AppLogger.warning(_logTag, 'Location service disabled');
      return null;
    }

    // 2. Проверка/запрос разрешения
    var permission = await _client.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await _client.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      AppLogger.warning(_logTag, 'Permission denied: $permission');
      return null;
    }

    // 3. Слушаем поток позиций
    final completer = Completer<Position?>();
    Position? best;

    final stream = _client.getPositionStream(accuracy: accuracy);

    final sub = stream.listen(
      (pos) {
        // Сохраняем лучшую по accuracy
        if (best == null || pos.accuracy < best!.accuracy) {
          best = pos;
          AppLogger.info(
            _logTag,
            'Position: ${pos.latitude},${pos.longitude} '
            'accuracy=${pos.accuracy.round()}m',
          );
        }
        // Если достигли нужной точности — завершаем
        if (pos.accuracy <= minAccuracy && !completer.isCompleted) {
          completer.complete(pos);
        }
      },
      onError: (Object e, StackTrace st) {
        AppLogger.warning(_logTag, 'Stream error', e);
        if (!completer.isCompleted) completer.complete(best);
      },
    );

    // 4. Таймаут
    Timer(timeout, () {
      if (!completer.isCompleted) {
        AppLogger.warning(
          _logTag,
          'Timeout. Best accuracy: '
          '${best?.accuracy.round() ?? "none"}m',
        );
        completer.complete(best);
      }
    });

    final result = await completer.future;
    await sub.cancel();
    return result;
  }

  /// Проверить, включена ли служба геолокации.
  static Future<bool> isServiceEnabled() => _client.isServiceEnabled();

  /// Проверить, выдано ли разрешение.
  static Future<bool> hasPermission() async {
    final p = await _client.checkPermission();
    return p == LocationPermission.whileInUse || p == LocationPermission.always;
  }
}
