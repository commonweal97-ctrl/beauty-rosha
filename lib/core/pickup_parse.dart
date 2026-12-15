// lib/core/pickup_parse.dart
import 'package:beauty_rosha/models/pickup_cluster.dart';
import 'package:beauty_rosha/models/pickup_point.dart';

/// SSOT-парсинг списка точек ПВЗ из ответа API.
///
/// Единая точка для `_loadPoints`, `_loadMore`, `_loadForViewport`
/// (zoom>=15) и `singles` из clusters-ответа.
List<PickupPoint> parsePickupPoints(List<dynamic>? raw) {
  if (raw == null || raw.isEmpty) return const [];
  return raw
      .whereType<Map<String, dynamic>>()
      .map(PickupPoint.fromJson)
      .toList();
}

/// SSOT-парсинг списка кластеров из ответа `/api/pickup/clusters`.
List<PickupCluster> parsePickupClusters(List<dynamic>? raw) {
  if (raw == null || raw.isEmpty) return const [];
  return raw
      .whereType<Map<String, dynamic>>()
      .map(PickupCluster.fromJson)
      .toList();
}
