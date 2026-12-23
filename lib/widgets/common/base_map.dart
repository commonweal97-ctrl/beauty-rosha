import 'package:beauty_rosha/widgets/common/map_tile_layer.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Красный пин выбранной точки (SSOT для courier_address_screen/sheet).
Marker buildRedPinMarker(LatLng point) {
  return Marker(
    point: point,
    width: 40,
    height: 40,
    child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
  );
}

/// Базовая карта (SSOT): FlutterMap + тайлы + маркеры + attribution.
///
/// Заменяет inline-FlutterMap в store_map_screen, pickup_map_screen,
/// courier_address_screen, courier_address_sheet, service_screen.
/// Управляет MapController (создание/dispose) внутри.
class BaseMap extends StatefulWidget {
  /// Создаёт базовую карту.
  const BaseMap({
    required this.initialCenter,
    this.initialZoom = 14,
    this.markers = const <Marker>[],
    this.extraLayers = const <Widget>[],
    this.onTap,
    this.onMapReady,
    this.onPositionChanged,
    this.onMapEvent,
    this.showAttribution = true,
    this.mapKey,
    super.key,
  });

  /// Начальный центр карты.
  final LatLng initialCenter;

  /// Начальный зум.
  final double initialZoom;

  /// Маркеры (рендерятся в MarkerLayer, если непусто).
  final List<Marker> markers;

  /// Дополнительные слои (PolylineLayer/CircleLayer и т.п.) — после маркеров.
  final List<Widget> extraLayers;

  /// Тап по карте.
  final void Function(TapPosition tapPosition, LatLng point)? onTap;

  /// Колбэк с MapController (для move/камеры).
  final void Function(MapController controller)? onMapReady;

  /// Смещение камеры.
  // Контракт flutter_map: onPositionChanged(MapCamera, bool hasGesture) —
  // позиционный bool в API плагина, не наш API.
  // ignore: avoid_positional_boolean_parameters
  final void Function(MapCamera camera, bool hasGesture)? onPositionChanged;

  /// Событие карты (MapEvent).
  final void Function(MapEvent event)? onMapEvent;

  /// Показывать attribution (по умолчанию да).
  final bool showAttribution;

  /// Ключ FlutterMap (для пересоздания при смене store).
  final Key? mapKey;

  @override
  State<BaseMap> createState() => _BaseMapState();
}

class _BaseMapState extends State<BaseMap> {
  final MapController _controller = MapController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      key: widget.mapKey,
      mapController: _controller,
      options: MapOptions(
        initialCenter: widget.initialCenter,
        initialZoom: widget.initialZoom,
        onTap: widget.onTap,
        onMapReady: () => widget.onMapReady?.call(_controller),
        onPositionChanged: widget.onPositionChanged,
        onMapEvent: widget.onMapEvent,
      ),
      children: [
        buildMapTileLayer(),
        if (widget.markers.isNotEmpty) MarkerLayer(markers: widget.markers),
        ...widget.extraLayers,
        if (widget.showAttribution) buildMapAttribution(),
      ],
    );
  }
}
