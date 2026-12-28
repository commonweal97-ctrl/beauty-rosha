// lib/screens/checkout/pickup_map_preload.dart
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/pickup_urls.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/geolocation_service.dart';
import 'package:beauty_rosha/widgets/common/map_tile_layer.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const _logTag = 'PickupMapScreen';

/// Предзагрузка тайлов карты ПВЗ (GPS → fallback на кластеры города).
Future<void> preloadPickupMapTiles({required BuildContext context}) async {
  // Приоритет 1: координаты города из CityProvider (из API)
  final cityProvider = context.read<CityProvider>();
  var center = const LatLng(53.23, 34.32);
  if (cityProvider.cityLat != null && cityProvider.cityLng != null) {
    center = LatLng(cityProvider.cityLat!, cityProvider.cityLng!);
  } else {}

  try {
    // Для предзагрузки тайлов GPS не нужен — короткий таймаут
    final position = await GeolocationService.getAccuratePosition(
      timeout: const Duration(seconds: 3),
      minAccuracy: 1000,
      accuracy: LocationAccuracy.low,
    );
    if (position != null) {
      center = LatLng(position.latitude, position.longitude);
    } else {
      throw Exception('no position');
    }
  } on Exception catch (_) {
    try {
      if (!context.mounted) return;
      final cp = context.read<CityProvider>();
      final fallbackBbox = (cp.cityLat != null && cp.cityLng != null)
          ? '${cp.cityLat! - 0.15},${cp.cityLng! - 0.15},'
                '${cp.cityLat! + 0.15},${cp.cityLng! + 0.15}'
          : '50,30,60,40';
      final result = await ApiService.get(
        pickupClustersUrl(
          city: cp.city,
          region: cp.region,
          bbox: fallbackBbox,
          zoom: 11,
        ),
      );

      if (!context.mounted) return;

      if (result.isSuccess) {
        final data = result.valueOrNull?['data'];
        if (data is Map) {
          final clusters = (data['clusters'] as List?) ?? const [];
          final singles = (data['singles'] as List?) ?? const [];
          if (clusters.isNotEmpty && clusters.first is Map) {
            final first = clusters.first as Map;
            center = LatLng(
              (first['lat'] as num? ?? 53.23).toDouble(),
              (first['lng'] as num? ?? 34.32).toDouble(),
            );
          } else if (singles.isNotEmpty && singles.first is Map) {
            final first = singles.first as Map;
            center = LatLng(
              (first['lat'] as num? ?? 53.23).toDouble(),
              (first['lng'] as num? ?? 34.32).toDouble(),
            );
          }
        }
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'preloadMapTiles/clusters failed', e);
    }
  }

  if (!context.mounted) return;
  await preloadMapTiles(context: context, center: center);
}
