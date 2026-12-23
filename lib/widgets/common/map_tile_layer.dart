// lib/widgets/common/map_tile_layer.dart
//
// Единый слой тайлов карты для всего проекта.
// OSM + инверсия цветов для тёмной темы.
// Используется ВЕЗДЕ, где есть FlutterMap.

import 'dart:math';
import 'dart:typed_data';

import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Пустой TileProvider (тесты: тайлы не грузятся, без сети/Dio/Timer).
class _NoTilesProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(transparentPng);
}

/// Прозрачный 1x1 PNG.
final transparentPng = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

/// DI-seam: отключить реальные тайлы (тесты — без сети/Dio/Timer).
class MapTileLayer {
  /// Включены ли реальные тайлы (default true). Для тестов — false.
  static bool tilesEnabled = true;

  /// DI-seam: включить/выключить тайлы (тесты).
  // ignore: use_setters_to_change_properties — static setter нельзя в Dart
  static void setTilesEnabled({required bool enabled}) {
    tilesEnabled = enabled;
  }

  /// Сбросить к реальным тайлам.
  static void resetTiles() {
    tilesEnabled = true;
  }
}

/// URL-шаблон тайлов OSM (SSOT для всего проекта).
const String mapTileUrlTemplate =
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// Возвращает готовый TileLayer с кэшем,
/// инвертированный для тёмной темы (через ColorFiltered).
///
/// Использование:
/// ```dart
/// FlutterMap(
///   options: MapOptions(...),
///   children: [
///     buildMapTileLayer(),
///     ...other layers
///   ],
/// );
/// ```

Widget buildMapTileLayer() {
  return Builder(
    builder: (context) {
      final isDark = Theme.of(context).brightness == Brightness.dark;

      final baseLayer = TileLayer(
        urlTemplate: mapTileUrlTemplate,
        userAgentPackageName: 'com.beautyrosha.app',
        tileProvider: MapTileLayer.tilesEnabled
            ? CachedTileProvider(store: MemCacheStore())
            : _NoTilesProvider(),
      );

      if (!isDark) return baseLayer;

      return ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          -0.85,
          0,
          0,
          0,
          210,
          0,
          -0.85,
          0,
          0,
          210,
          0,
          0,
          -0.85,
          0,
          210,
          0,
          0,
          0,
          1,
          0,
        ]),
        child: baseLayer,
      );
    },
  );
}

/// Атрибуция для карт (обязательно по ToS OpenStreetMap).
/// Добавляй в `children` FlutterMap ПОСЛЕ всех слоёв:
///
/// ```dart
/// FlutterMap(
///   options: MapOptions(...),
///   children: [
///     buildMapTileLayer(),
///     ...другие слои,
///     buildMapAttribution(),
///   ],
/// );
/// ```
Widget buildMapAttribution() {
  return Builder(
    builder: (context) {
      final isDark = Theme.of(context).brightness == Brightness.dark;

      return Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 6),
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.55)
                    : Colors.white.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '© OpenStreetMap',
                style: TextStyle(
                  fontSize: 10,
                  height: 1,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.85)
                      : Colors.black.withValues(alpha: 0.7),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Прелоад тайлов OSM вокруг [center] (radius × radius).
///
/// Единая точка для pickup_map и checkout_screen
/// (правило 100 — дубль убран).
Future<void> preloadMapTiles({
  required BuildContext context,
  required LatLng center,
  int zoom = 12,
  int radius = 1,
}) async {
  final n = pow(2, zoom).toDouble();
  final tileX = ((center.longitude + 180) / 360 * n).floor();
  final latRad = center.latitude * pi / 180;
  final tileY = ((1 - log(tan(latRad) + 1 / cos(latRad)) / pi) / 2 * n).floor();

  for (var dx = -radius; dx <= radius; dx++) {
    for (var dy = -radius; dy <= radius; dy++) {
      final url = mapTileUrlTemplate
          .replaceAll('{z}', '$zoom')
          .replaceAll('{x}', '${tileX + dx}')
          .replaceAll('{y}', '${tileY + dy}');
      try {
        if (!context.mounted) return;
        await precacheImage(NetworkImage(url), context);
      } on Exception {
        // Тайл не загрузился — не критично.
      }
    }
  }
}
