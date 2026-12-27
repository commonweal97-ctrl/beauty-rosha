// lib/providers/cart/cart_checked_ids.dart
/// A-6: фильтр «доступных» товаров (checkedIds). Чистые функции:
/// принимают details, возвращают `Set<int>`. Без state/notifyListeners.
/// DRY: используется в CartProvider (init/reload/sync/toggleAll).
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

  /// A-6 (27.12): выбор после reload/sync БЕЗ сброса пользовательских галочек.
  /// - пользователь ещё не менял выбор -> все доступные (default);
  /// - менял -> сохраняем только его выбор ∩ доступные
  ///   (снятые/удалённые/недоступные уходят, новые не отмечаются сами).
  static Set<int> resolve({
    required Map<int, Map<String, dynamic>> details,
    required Set<int> previousChecked,
    required bool selectionTouched,
  }) {
    final availableIds = available(details);
    if (!selectionTouched) return availableIds;
    return availableIds.intersection(previousChecked);
  }
}
