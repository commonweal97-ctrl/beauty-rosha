// lib/core/color_utils.dart
//
// Hex → Color (для цветов статусов/меток, которые отдаёт сервер).

import 'package:flutter/material.dart';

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
