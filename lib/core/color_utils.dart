// lib/core/color_utils.dart
//
// Hex → Color (для цветов статусов/меток, которые отдаёт сервер).

import 'package:material_ui/material_ui.dart';

/// Hex-строка (`#RRGGBB` / `RRGGBB` / `#AARRGGBB`) → [Color].
///
/// Если строка пустая/невалидная — возвращает [fallback].
Color hexToColor(String? hex, {Color fallback = Colors.black}) {
  if (hex == null) return fallback;
  var s = hex.trim();
  if (s.isEmpty) return fallback;
  s = s.replaceFirst('#', '');
  if (s.length == 3) {
    s = s.split('').map((c) => '$c$c').join();
  }
  if (s.length == 6) s = 'FF$s';
  if (s.length != 8) return fallback;
  final value = int.tryParse(s, radix: 16);
  if (value == null) return fallback;
  return Color(value);
}

/// Поднимает светлоту слишком тёмного цвета, сохраняя оттенок,
/// чтобы он читался на тёмной поверхности.
Color readableColor(Color color) {
  if (color.computeLuminance() >= 0.3) return color;
  final hsl = HSLColor.fromColor(color);
  if (hsl.lightness >= 0.68) return color;
  return hsl.withLightness(0.68).toColor();
}

/// Цвет с сервера, читаемый на текущей поверхности темы.
///
/// В светлой теме возвращает исходный цвет (SSOT), в тёмной —
/// осветляет слишком тёмные оттенки, сохраняя тон.
Color readableOnSurface(BuildContext context, Color color) {
  if (Theme.of(context).brightness != Brightness.dark) return color;
  return readableColor(color);
}
