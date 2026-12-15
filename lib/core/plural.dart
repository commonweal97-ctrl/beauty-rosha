// lib/core/plural.dart
//
// Склонение существительных (1 товар / 2 товара / 5 товаров).

/// Склонение «товар» по числу (только слово, без числа).
String itemsWord(int n) {
  final m10 = n % 10;
  final m100 = n % 100;
  if (m10 == 1 && m100 != 11) return 'товар';
  if (m10 >= 2 && m10 <= 4 && (m100 < 10 || m100 >= 20)) {
    return 'товара';
  }
  return 'товаров';
}

/// Склонение «товар» по числу (с числом).
String formatItemsCount(int n) {
  final m10 = n % 10;
  final m100 = n % 100;
  if (m10 == 1 && m100 != 11) return '$n товар';
  if (m10 >= 2 && m10 <= 4 && (m100 < 10 || m100 >= 20)) {
    return '$n товара';
  }
  return '$n товаров';
}
