// lib/providers/cart/cart_provider_mutations.dart
part of '../cart_provider.dart';

void _addItemFull(
  CartProvider p,
  Map<String, dynamic> productData,
  int quantity,
) {
  final pid = productData['product_id'] as int;
  final stock = (productData['stock'] ?? 0) as int;
  final oldQty = p._items[pid] ?? 0;
  final actualQty = (oldQty + quantity).clamp(
    0,
    stock > 0 ? stock : oldQty + quantity,
  );
  p._items[pid] = actualQty;
  p._details[pid] = Map<String, dynamic>.from(productData);
  p._details[pid]!['quantity'] = actualQty;
  p._loaded = true;

  p._totalCount = p._items.values.fold(0, (sum, qty) => sum + qty);

  if (!(p._details[pid]?['unavailable'] == true ||
      ((p._details[pid]?['stock'] as num?) ?? 0) <= 0)) {
    p._checkedIds.add(pid);
  }

  _recalculateLocal(p, p._checkedIds);

  unawaited(_saveToCache(p));
  p._notify();

  CrashlyticsService.log('Added to cart: product $pid, qty $quantity');

  p._addToCartFn(pid, quantity: quantity).then((result) {
    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'addToCart($pid) failed: ${result.errorOrNull?.message}',
      );
      // 🔥 ОТКАТ локального изменения (товар не принят сервером)
      if (p._disposed) return;
      if (oldQty > 0) {
        // Было до добавления — вернуть oldQty
        p._items[pid] = oldQty;
        p._details[pid]?['quantity'] = oldQty;
      } else {
        // Не было — удалить
        p._items.remove(pid);
        p._details.remove(pid);
        p._checkedIds.remove(pid);
      }
      p._totalCount = p._items.values.fold(0, (sum, qty) => sum + qty);
      _recalculateLocal(p, Set<int>.from(p._checkedIds));
      unawaited(_saveToCache(p));
      p._notify();
    }
  });
}

void _recalculateLocal(CartProvider p, Set<int> checkedIds) {
  p._checkedIds = checkedIds;

  if (checkedIds.isEmpty) {
    // Инвалидируем in-flight расчёт акций: ответ для старого выбора
    // не должен вернуть суммы после снятия всех галочек.
    p._promoRequestSeq++;
    _resetSelectionTotals(p);
    // totalCount — бейдж корзины (все товары), не выбранные.
    p._totalCount = _itemsCount(p);
    p._notify();
    return;
  }

  _loadPromotions(p, checkedIds.toList());
}

Future<void> _updateQuantity(CartProvider p, int productId, int newQty) async {
  final stock = (p._details[productId]?['stock'] ?? 0) as int;
  final effectiveQty = stock > 0 && newQty > stock ? stock : newQty;
  if (effectiveQty <= 0) {
    p._items.remove(productId);
    p._details.remove(productId);
    p._checkedIds.remove(productId);

    unawaited(CrashlyticsService.log('Removed from cart: product $productId'));
  } else {
    p._items[productId] = effectiveQty;
    if (p._details.containsKey(productId)) {
      p._details[productId]!['quantity'] = effectiveQty;
    }

    unawaited(
      CrashlyticsService.log(
        'Updated cart quantity: product $productId, qty $effectiveQty',
      ),
    );
  }
  await _saveToCache(p);
  p._notify();

  unawaited(
    p._updateQuantityFn(productId, effectiveQty).then((result) {
      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'updateQuantity($productId) failed: '
          '${result.errorOrNull?.message}',
        );
      }
    }),
  );

  if (p._items.isNotEmpty && p._checkedIds.isNotEmpty) {
    unawaited(_loadPromotions(p, p._checkedIds.toList()));
  } else if (p._checkedIds.isEmpty) {
    p._promoRequestSeq++;
    _resetSelectionTotals(p);
    p._totalCount = _itemsCount(p);
    p._notify();
  }
}

Future<void> _removeItem(CartProvider p, int productId) async {
  p._items.remove(productId);
  p._details.remove(productId);
  p._checkedIds.remove(productId);
  await _saveToCache(p);
  p._notify();

  unawaited(CrashlyticsService.log('Removed from cart: product $productId'));

  unawaited(
    p._removeFromCartFn(productId).then((result) {
      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'removeFromCart($productId) failed: '
          '${result.errorOrNull?.message}',
        );
      }
    }),
  );

  if (p._items.isNotEmpty) {
    if (p._checkedIds.isNotEmpty) {
      unawaited(_loadPromotions(p, p._checkedIds.toList()));
    } else {
      p._promoRequestSeq++;
      _resetSelectionTotals(p);
      p._totalCount = _itemsCount(p);
    }
  } else {
    p._promoRequestSeq++;
    _resetSelectionTotals(p);
    p
      .._totalCount = 0
      .._hasCard = false
      .._checkedIds.clear()
      .._selectionTouched = false;
  }
  await _saveToCache(p);
  p._notify();
}

Future<void> _removeItemSilent(CartProvider p, int productId) async {
  p._items.remove(productId);
  p._details.remove(productId);
  p._checkedIds.remove(productId);
  await _saveToCache(p);

  AppLogger.info(_logTag, 'removeItemSilent: $productId');
  p._notify();

  final result = await p._removeFromCartFn(productId);

  if (result.isFailure) {
    AppLogger.warning(
      _logTag,
      'removeItemSilent($productId) failed: '
      '${result.errorOrNull?.message}',
    );
  }
}

Future<void> _removeMultiple(CartProvider p, List<int> productIds) async {
  if (productIds.isEmpty) return; // guard: пустой список — no-op (Bug-2 fix)
  for (final pid in productIds) {
    p._items.remove(pid);
    p._details.remove(pid);
    p._checkedIds.remove(pid);
  }
  if (p._items.isEmpty) {
    p._promoRequestSeq++;
    _resetSelectionTotals(p);
    p
      .._totalCount = 0
      .._hasCard = false
      .._checkedIds.clear()
      .._selectionTouched = false;
  } else if (p._checkedIds.isNotEmpty) {
    unawaited(_loadPromotions(p, p._checkedIds.toList()));
  } else {
    p._promoRequestSeq++;
    _resetSelectionTotals(p);
    p._totalCount = _itemsCount(p);
  }
  await _saveToCache(p);
  p._notify();

  final result = await p._removeMultipleFn(productIds);

  if (result.isFailure) {
    AppLogger.warning(
      _logTag,
      'removeMultiple failed: ${result.errorOrNull?.message}',
    );
  }
}

Future<void> _removeFromCart(CartProvider p, int productId) async {
  p._items.remove(productId);
  p._details.remove(productId);
  p._checkedIds.remove(productId);
  await _saveToCache(p);
  p._notify();

  unawaited(CrashlyticsService.log('Removed from cart: product $productId'));

  unawaited(
    p._removeFromCartFn(productId).then((result) {
      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'removeFromCart($productId) failed: '
          '${result.errorOrNull?.message}',
        );
      }
    }),
  );

  if (p._items.isEmpty) {
    p._promoRequestSeq++;
    _resetSelectionTotals(p);
    p
      .._totalCount = 0
      .._hasCard = false
      .._checkedIds.clear()
      .._selectionTouched = false;
  } else if (p._checkedIds.isNotEmpty) {
    unawaited(_loadPromotions(p, p._checkedIds.toList()));
  } else {
    p._promoRequestSeq++;
    _resetSelectionTotals(p);
    p._totalCount = _itemsCount(p);
  }

  await _saveToCache(p);
  p._notify();
}

void _addItem(CartProvider p, int productId, int quantity) {
  if (quantity <= 0) return;
  p._items[productId] = (p._items[productId] ?? 0) + quantity;
  unawaited(_saveToCache(p));
  p._notify();
}

void _clearCart(CartProvider p) {
  p
    .._promoRequestSeq += 1
    .._items.clear()
    .._details.clear()
    .._checkedIds.clear()
    .._selectionTouched = false;
  _resetSelectionTotals(p);
  p
    .._totalCount = 0
    .._hasCard = false
    .._cardStatus = null;
  unawaited(_saveToCache(p));
  p._notify();

  CrashlyticsService.log('Cart cleared');
}
