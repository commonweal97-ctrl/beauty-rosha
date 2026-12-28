import 'dart:convert';

import 'package:beauty_rosha/core/json_utils.dart';

/// Парсит список товаров офлайн-покупки из JSON-массива или строки.
List<Map<String, dynamic>> parseOfflinePurchaseItems(Object? items) {
  if (items == null) return [];
  if (items is List) {
    return items.whereType<Map<String, dynamic>>().toList();
  }
  if (items is String) {
    try {
      final decoded = jsonDecode(items);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
    } on Exception catch (_) {
      // Штатный fallback — не удалось распарсить строку.
    }
  }
  return [];
}

/// Преобразует значение в double (или 0 при ошибке).
double parseOfflinePurchaseDouble(dynamic value) {
  if (value == null) return 0;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0;
}

/// Форматирует дату покупки в вид `dd.MM.yyyy`.
String formatOfflinePurchaseDate(String dateStr) {
  if (dateStr.isEmpty) return '';
  try {
    final date = DateTime.parse(dateStr);
    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.${date.year}';
  } on Exception catch (_) {
    return dateStr;
  }
}

/// Берёт до двух изображений товаров для карточки чека.
List<String> offlinePurchaseImages(List<Map<String, dynamic>> items) {
  final images = <String>[];
  for (final item in items) {
    final img =
        asString(item['main_image_card']) ?? asString(item['main_image']);
    if (img != null && img.isNotEmpty && images.length < 2) {
      images.add(img.replaceAll('main.webp', 'main_card.webp'));
    }
  }
  return images;
}
