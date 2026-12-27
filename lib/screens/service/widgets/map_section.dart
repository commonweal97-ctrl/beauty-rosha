import 'package:beauty_rosha/widgets/common/base_map.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Секция «Мы на карте» (карта + маркер офиса).
class MapSection extends StatelessWidget {
  /// Создаёт секцию.
  const MapSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Мы на карте',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 200,
            child: BaseMap(
              initialCenter: const LatLng(53.229247, 34.322058),
              initialZoom: 15,
              markers: [
                Marker(
                  point: const LatLng(53.229247, 34.322058),
                  width: 40,
                  height: 40,
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 40,
                    height: 40,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
