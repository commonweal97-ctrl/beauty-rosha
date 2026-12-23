import 'package:beauty_rosha/widgets/common/base_map.dart';
import 'package:beauty_rosha/widgets/common/map_tile_layer.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  test('buildRedPinMarker -> красный пин 40x40', () {
    final marker = buildRedPinMarker(const LatLng(53.23, 34.32));
    expect(marker.point, const LatLng(53.23, 34.32));
    expect(marker.width, 40);
    expect(marker.height, 40);
    final icon = marker.child as Icon;
    expect(icon.icon, Icons.location_pin);
    expect(icon.color, Colors.red);
    expect(icon.size, 40);
  });

  testWidgets('BaseMap рендерит FlutterMap + маркеры', (tester) async {
    MapTileLayer.tilesEnabled = false;
    addTearDown(() => MapTileLayer.tilesEnabled = true);
    await tester.pumpWidget(
      pumpApp(
        const SizedBox(
          height: 300,
          child: BaseMap(
            initialCenter: LatLng(53.23, 34.32),
            markers: [
              Marker(
                point: LatLng(53.23, 34.32),
                width: 40,
                height: 40,
                child: Icon(Icons.store),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byIcon(Icons.store), findsOneWidget);
  });

  testWidgets('BaseMap onTap вызывается', (tester) async {
    MapTileLayer.tilesEnabled = false;
    addTearDown(() => MapTileLayer.tilesEnabled = true);
    var tapped = false;
    await tester.pumpWidget(
      pumpApp(
        SizedBox(
          height: 300,
          child: BaseMap(
            initialCenter: const LatLng(53.23, 34.32),
            onTap: (_, _) => tapped = true,
          ),
        ),
      ),
    );
    await tester.pump();
    final center = tester.getCenter(find.byType(FlutterMap));
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tapped, isTrue);
  });

  testWidgets('BaseMap showAttribution: false — без attribution', (
    tester,
  ) async {
    MapTileLayer.tilesEnabled = false;
    addTearDown(() => MapTileLayer.tilesEnabled = true);
    await tester.pumpWidget(
      pumpApp(
        const SizedBox(
          height: 300,
          child: BaseMap(
            initialCenter: LatLng(53.23, 34.32),
            showAttribution: false,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(FlutterMap), findsOneWidget);
  });
}
