// lib/providers/cart/cart_local_storage.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// A-6: локальное хранилище корзины (prefs). Чистые функции:
/// принимают items/details, возвращают Map/List. Без state/notifyListeners.
/// Локальное хранилище корзины (SharedPreferences): save/load/saveCount.
class CartLocalStorage {
  /// Сохранить корзину в prefs (items/details).
  static Future<void> save(
    String key,
    Map<int, int> items,
    Map<int, Map<String, dynamic>> details,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final cartData = <Map<String, dynamic>>[];
    for (final entry in items.entries) {
      final detail = details[entry.key];
      cartData.add({
        'product_id': entry.key,
        'quantity': entry.value,
        'name': detail?['name'] ?? '',
        'price': detail?['price'] ?? 0,
        'card_price': detail?['card_price'],
        'sale_price': detail?['sale_price'],
        'price_display': detail?['price_display'],
        'main_image': detail?['main_image'] ?? '',
        'main_image_card':
            detail?['main_image_card'] ??
            (detail?['main_image'] ?? '').toString().replaceAll(
              'main.webp',
              'main_card.webp',
            ),
        'stock': detail?['stock'] ?? 0,
        'brand': detail?['brand'] ?? '',
        'slug': detail?['slug'] ?? '',
      });
    }
    await prefs.setString(key, jsonEncode(cartData));
  }

  /// Распарсить сохранённую корзину (sync). null — нет/битые данные.
  static List<Map<String, dynamic>>? parse(String? saved) {
    if (saved == null || saved.isEmpty) return null;
    final raw = jsonDecode(saved);
    if (raw is! List) return null;
    return raw
        .whereType<Map<String, dynamic>>()
        .map(Map<String, dynamic>.from)
        .toList();
  }

  /// Загрузить корзину из prefs (null — нет/битые данные).
  static Future<List<Map<String, dynamic>>?> load(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return parse(prefs.getString(key));
  }

  /// Сохранить счётчик корзины (badge).
  static Future<void> saveCount(String key, int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, count);
  }

  /// Удалить корзину из prefs (logout / после sync).
  static Future<void> clear(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  /// A-6: применить распарсенные данные к state (items/details/totalCount).
  static ({
    Map<int, int> items,
    Map<int, Map<String, dynamic>> details,
    int totalCount,
  })?
  applyParsed(List<Map<String, dynamic>>? cartData) {
    if (cartData == null) return null;
    final items = <int, int>{};
    final details = <int, Map<String, dynamic>>{};
    for (final item in cartData) {
      final pid = item['product_id'] as int;
      final qty = item['quantity'] as int;
      items[pid] = qty;
      details[pid] = Map<String, dynamic>.from(item);
    }
    final totalCount = items.values.fold(0, (s, q) => s + q);
    return (items: items, details: details, totalCount: totalCount);
  }
}
