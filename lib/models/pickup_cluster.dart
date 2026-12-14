// lib/models/pickup_cluster.dart
import 'package:beauty_rosha/core/json_utils.dart';

/// Кластер точек на карте (группа ПВЗ).
class PickupCluster {
  /// Создаёт кластер.
  PickupCluster({
    required this.lat,
    required this.lng,
    required this.count,
    required this.provider,
    this.bounds,
  });

  /// Парсит из JSON (`lat`, `lng`, `count`, `provider`, `bounds`).
  factory PickupCluster.fromJson(Map<String, dynamic> j) {
    Map<String, double>? bounds;
    if (j['bounds'] != null) {
      final b = j['bounds'] as Map<String, dynamic>;
      bounds = {
        'minLat': (b['minLat'] as num).toDouble(),
        'maxLat': (b['maxLat'] as num).toDouble(),
        'minLng': (b['minLng'] as num).toDouble(),
        'maxLng': (b['maxLng'] as num).toDouble(),
      };
    }
    return PickupCluster(
      lat: (j['lat'] as num).toDouble(),
      lng: (j['lng'] as num).toDouble(),
      count: (j['count'] as num).toInt(),
      provider: asString(j['provider']) ?? '',
      bounds: bounds,
    );
  }

  /// Широта.
  final double lat;

  /// Долгота.
  final double lng;

  /// Количество точек.
  final int count;

  /// Провайдер.
  final String provider;

  /// Границы (bbox) для зума.
  final Map<String, double>? bounds;
}
