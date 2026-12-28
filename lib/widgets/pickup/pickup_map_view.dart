// lib/widgets/pickup/pickup_map_view.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/pickup_cluster.dart';
import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:beauty_rosha/models/pickup_provider_meta.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/widgets/common/base_map.dart';
import 'package:beauty_rosha/widgets/pickup/pickup_city_info_bar.dart';
import 'package:beauty_rosha/widgets/pickup/pickup_map_controls.dart';
import 'package:beauty_rosha/widgets/pickup/pickup_provider_filter.dart';
import 'package:beauty_rosha/widgets/pickup/pickup_single_marker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Карта ПВЗ с кластерами, одиночными метками и оверлеями управления.
class PickupMapView extends StatelessWidget {
  /// Создаёт карту ПВЗ.
  const PickupMapView({
    required this.points,
    required this.clusters,
    required this.singles,
    required this.currentZoom,
    required this.userLocation,
    required this.isLocating,
    required this.viewportLoading,
    required this.mapController,
    required this.activeProviders,
    required this.metaFor,
    required this.daysLabelFor,
    required this.onMapReady,
    required this.onMapTap,
    required this.onMapChanged,
    required this.onClusterTap,
    required this.onSelectPoint,
    required this.onOpenCityPicker,
    required this.onToggleProvider,
    required this.onLocate,
    super.key,
  });

  /// Одиночные точки на карте (для zoom >= 15).
  final List<PickupPoint> points;

  /// Кластеры (для zoom < 15).
  final List<PickupCluster> clusters;

  /// Одиночные точки (для zoom < 15).
  final List<PickupPoint> singles;

  /// Текущий zoom.
  final int currentZoom;

  /// Координаты пользователя.
  final LatLng? userLocation;

  /// Идёт запрос геолокации.
  final bool isLocating;

  /// Идёт загрузка данных для вьюпорта.
  final bool viewportLoading;

  /// Контроллер карты (для контролов zoom/locate).
  final MapController? mapController;

  /// Активные провайдеры фильтра.
  final Set<String> activeProviders;

  /// Метаданные по провайдеру.
  final ProviderMeta Function(String provider) metaFor;

  /// Подпись срока доставки по провайдеру.
  final String Function(String provider) daysLabelFor;

  /// Карта готова (передан MapController).
  final void Function(MapController controller) onMapReady;

  /// Тап по карте.
  final VoidCallback onMapTap;

  /// Изменение позиции карты.
  final void Function(MapCamera camera, bool hasGesture) onMapChanged;

  /// Тап по кластеру.
  final void Function(PickupCluster cluster) onClusterTap;

  /// Выбор одиночной точки.
  final void Function(PickupPoint point) onSelectPoint;

  /// Открыть выбор города.
  final VoidCallback onOpenCityPicker;

  /// Переключить провайдера в фильтре.
  final void Function(String provider) onToggleProvider;

  /// Перейти к местоположению пользователя.
  final VoidCallback onLocate;

  @override
  Widget build(BuildContext context) {
    final points = this.points
        .where((p) => activeProviders.contains(p.provider))
        .toList();
    final clusters = this.clusters
        .where((c) => activeProviders.contains(c.provider))
        .toList();
    final singles = this.singles
        .where((p) => activeProviders.contains(p.provider))
        .toList();

    // Приоритет 1: CityProvider.coords (центр города)
    final cityProvider = context.read<CityProvider>();
    LatLng center;
    if (cityProvider.cityLat != null && cityProvider.cityLng != null) {
      center = LatLng(cityProvider.cityLat!, cityProvider.cityLng!);
    } else if (points.isNotEmpty) {
      center = LatLng(points.first.lat, points.first.lng);
    } else if (singles.isNotEmpty) {
      center = LatLng(singles.first.lat, singles.first.lng);
    } else if (clusters.isNotEmpty) {
      center = LatLng(clusters.first.lat, clusters.first.lng);
    } else {
      center = const LatLng(53.23, 34.32);
    }

    return Stack(
      children: [
        BaseMap(
          initialCenter: center,
          initialZoom: 12,
          onMapReady: onMapReady,
          onTap: (_, _) => onMapTap(),
          onPositionChanged: onMapChanged,
          extraLayers: [
            if (currentZoom < 15 && clusters.isNotEmpty)
              MarkerLayer(
                markers: clusters.map((c) {
                  final meta = metaFor(c.provider);
                  final size = 32 + c.count.clamp(0, 100) * 0.5;
                  return Marker(
                    point: LatLng(c.lat, c.lng),
                    width: size,
                    height: size,
                    child: GestureDetector(
                      onTap: () => onClusterTap(c),
                      child: Container(
                        decoration: BoxDecoration(
                          color: meta.color.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: meta.color.withValues(alpha: 0.4),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          c.count > 99 ? '99+' : '${c.count}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            if (currentZoom < 15 && singles.isNotEmpty)
              MarkerLayer(
                markers: singles
                    .map(
                      (p) => Marker(
                        point: LatLng(p.lat, p.lng),
                        width: 44,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => onSelectPoint(p),
                          child: PickupSingleMarker(meta: metaFor(p.provider)),
                        ),
                      ),
                    )
                    .toList(),
              ),
            if (currentZoom >= 15)
              MarkerLayer(
                markers: points
                    .map(
                      (p) => Marker(
                        point: LatLng(p.lat, p.lng),
                        width: 44,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => onSelectPoint(p),
                          child: PickupSingleMarker(meta: metaFor(p.provider)),
                        ),
                      ),
                    )
                    .toList(),
              ),
            if (userLocation != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: userLocation!,
                    width: 80,
                    height: 60,
                    child: const _UserLocationMarker(),
                  ),
                ],
              ),
          ],
        ),
        if (viewportLoading)
          Positioned(
            top: 70,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: context.colors.surface.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.colors.brand,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Загрузка...',
                    style: TextStyle(
                      fontSize: 11,
                      color: context.colors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        PickupCityInfoBar(
          city: context.watch<CityProvider>().city,
          isFree:
              context.watch<CartProvider>().finalTotal >=
              context.watch<CityProvider>().freeDeliveryThreshold,
          freeThreshold: context
              .watch<CityProvider>()
              .freeDeliveryThreshold
              .toDouble(),
          onOpenCityPicker: onOpenCityPicker,
        ),
        Positioned(
          bottom: 20,
          left: 16,
          right: 16,
          child: PickupProviderFilter(
            activeProviders: activeProviders,
            daysLabelFor: daysLabelFor,
            onToggle: onToggleProvider,
          ),
        ),
        PickupMapControls(
          onZoomIn: () => mapController?.move(
            mapController?.camera.center ?? const LatLng(53.23, 34.32),
            (mapController?.camera.zoom ?? 12) + 1,
          ),
          onZoomOut: () => mapController?.move(
            mapController?.camera.center ?? const LatLng(53.23, 34.32),
            (mapController?.camera.zoom ?? 12) - 1,
          ),
          onLocate: onLocate,
          isLocating: isLocating,
        ),
      ],
    );
  }
}

class _UserLocationMarker extends StatelessWidget {
  const _UserLocationMarker();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: const Color(0xFF2196F3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2196F3).withValues(alpha: 0.4),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 4,
              ),
            ],
          ),
          child: const Text(
            'Я тут',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2196F3),
            ),
          ),
        ),
        const Icon(Icons.arrow_drop_down, size: 14, color: Color(0xFF2196F3)),
      ],
    );
  }
}
