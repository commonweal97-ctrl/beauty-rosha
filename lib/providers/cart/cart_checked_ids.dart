// lib/providers/cart/cart_checked_ids.dart
/// A-6: фильтр «доступных» товаров (checkedIds). Чистые функции:
/// принимают details, возвращают `Set<int>`. Без state/notifyListeners.
/// DRY: используется в _initCheckedIds, toggleAll, syncFromServer.
class CartCheckedIds {
  /// Доступные товары: не unavailable и stock > 0.
  static Set<int> available(Map<int, Map<String, dynamic>> details) {
    return details.keys
        .where(
          (id) =>
              !(details[id]?['unavailable'] == true ||
                  ((details[id]?['stock'] as num?) ?? 0) <= 0),
        )
        .toSet();
  }
}
