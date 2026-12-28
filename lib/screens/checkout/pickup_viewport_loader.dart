// lib/screens/checkout/pickup_viewport_loader.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/pickup_parse.dart';
import 'package:beauty_rosha/core/pickup_urls.dart';
import 'package:beauty_rosha/models/pickup_cluster.dart';
import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_map/flutter_map.dart';

const _logTag = 'PickupMapScreen';

/// Результат загрузки ПВЗ для текущего вьюпорта карты.
class PickupViewportResult {
  /// Создаёт результат.
  const PickupViewportResult({
    this.points,
    this.clusters = const [],
    this.singles = const [],
    this.fromCache = false,
  });

  /// Точки для zoom >= 15 (иначе null).
  final List<PickupPoint>? points;

  /// Кластеры для zoom < 15.
  final List<PickupCluster> clusters;

  /// Одиночные точки для zoom < 15.
  final List<PickupPoint> singles;

  /// Результат взят из кэша вьюпортов.
  final bool fromCache;

  /// Результат в режиме детальных точек.
  bool get isPointsResult => points != null;
}

/// Загрузчик ПВЗ по bbox/zoom с кэшем вьюпортов.
class PickupViewportLoader {
  final Map<String, PickupViewportResult> _cache = {};

  /// Загружает кластеры/точки для вьюпорта (или отдаёт из кэша).
  Future<PickupViewportResult?> load({
    required LatLngBounds bounds,
    required int zoom,
    required String city,
    required String? region,
    required double cartTotal,
  }) async {
    final bbox =
        '${bounds.south},${bounds.west},${bounds.north},${bounds.east}';
    final cacheKey = '${bbox}_$zoom';

    if (_cache.containsKey(cacheKey)) {
      final cached = _cache[cacheKey]!;
      return PickupViewportResult(
        clusters: cached.clusters,
        singles: cached.singles,
        fromCache: true,
      );
    }

    try {
      if (zoom < 15) {
        final res = await ApiService.get(
          pickupClustersUrl(
            city: city,
            region: region,
            bbox: bbox,
            zoom: zoom,
            cartTotal: cartTotal,
          ),
        );

        if (res.isFailure) {
          AppLogger.warning(
            _logTag,
            'clusters failed: ${res.errorOrNull?.message}',
          );
          return null;
        }

        final data = res.valueOrNull?['data'];
        if (data is Map) {
          final clustersRaw = (data['clusters'] as List?) ?? const [];
          final singlesRaw = (data['singles'] as List?) ?? const [];

          final result = PickupViewportResult(
            clusters: parsePickupClusters(clustersRaw),
            singles: parsePickupPoints(singlesRaw),
          );
          _cache[cacheKey] = result;
          return result;
        }
      } else {
        final url = pickupPointsUrl(
          city: city,
          region: region,
          bbox: bbox,
          limit: 500,
          cartTotal: cartTotal,
        );
        final res = await ApiService.get(url);

        if (res.isFailure) {
          AppLogger.warning(
            _logTag,
            'points failed: ${res.errorOrNull?.message}',
          );
          return null;
        }

        final data = res.valueOrNull?['data'];
        if (data is Map) {
          return PickupViewportResult(
            points: parsePickupPoints(data['points'] as List?),
          );
        }
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'loadForViewport failed', e);
    }
    return null;
  }
}
