// lib/core/pickup_format.dart
//
// Форматирование сроков доставки ПВЗ (1:1 из pickup_map_screen).

import 'package:beauty_rosha/models/pickup_point.dart';

/// Склонение числа дней: 1 день / 2 дня / 5 дней.
String formatDays(int days) {
  if (days % 10 == 1 && days % 100 != 11) return '$days день';
  if (days % 10 >= 2 &&
      days % 10 <= 4 &&
      (days % 100 < 10 || days % 100 >= 20)) {
    return '$days дня';
  }
  return '$days дней';
}

/// Формат срока доставки: «1-3» → «1 день – 3 дня», «5» → «5 дней».
String formatDeliveryDays(String daysStr) {
  final parts = daysStr.replaceAll(RegExp(r'[^0-9\-]'), '').split('-');
  if (parts.length == 2) {
    final min = int.tryParse(parts[0]) ?? 0;
    final max = int.tryParse(parts[1]) ?? 0;
    if (min == max) return formatDays(min);
    return '${formatDays(min)} – ${formatDays(max)}';
  }
  final single = int.tryParse(parts[0]) ?? 0;
  return formatDays(single);
}

/// Срок доставки по провайдеру (min-max дней из [PickupPoint.deliveryDays]).
///
/// Возвращает '' если точек/дней нет. Вынесено из pickup_map_screen
/// (правило 100 — SSOT форматирования).
String providerDaysLabel(List<PickupPoint> points, String provider) {
  final providerPoints = points.where((p) => p.provider == provider).toList();
  if (providerPoints.isEmpty) return '';

  final days = providerPoints
      .map((p) => p.deliveryDays)
      .where((d) => d.isNotEmpty)
      .toList();
  if (days.isEmpty) return '';

  final allDays = <int>[];
  for (final d in days) {
    final parts = d.replaceAll(RegExp(r'[^0-9\-]'), '').split('-');
    for (final part in parts) {
      final day = int.tryParse(part.trim());
      if (day != null) allDays.add(day);
    }
  }

  if (allDays.isEmpty) return '';
  allDays.sort();

  final min = allDays.first;
  final max = allDays.last;

  if (min == max) return formatDays(min);
  return '$min-${formatDays(max)}';
}
