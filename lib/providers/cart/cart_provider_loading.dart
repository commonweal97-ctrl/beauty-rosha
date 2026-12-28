// lib/providers/cart/cart_provider_loading.dart
part of '../cart_provider.dart';

void _loadLocalCartSync(CartProvider p) {
  SharedPreferences.getInstance().then((prefs) {
    if (p._disposed) return;
    try {
      final cartData = CartLocalStorage.parse(prefs.getString(_localCartKey));
      final applied = CartLocalStorage.applyParsed(cartData);
      if (applied != null) {
        p._items.addAll(applied.items);
        p._details.addAll(applied.details);
        p._totalCount = applied.totalCount;
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'loadLocalCartSync parse failed', e);
    }
    p._loaded = true;
    _resolveCheckedIds(p);
    if (!p._disposed) p._notify();
  });
}

Future<void> _syncGuestCartOnLogin(CartProvider p) async {
  await _loadLocalCart(p);
  await CartLoginSync.syncOnLogin(
    items: p._items,
    syncFn: CartService.syncCart,
    loadFullFn: p.loadFullCart,
    clearLocalFn: () => CartLocalStorage.clear(_localCartKey),
  );
}

void _resolveCheckedIds(CartProvider p) {
  p._checkedIds = CartCheckedIds.resolve(
    details: p._details,
    previousChecked: p._checkedIds,
    selectionTouched: p._selectionTouched,
  );
}

int _itemsCount(CartProvider p) =>
    p._items.values.fold(0, (sum, qty) => sum + qty);

void _resetSelectionTotals(CartProvider p) {
  p
    .._totalPrice = 0
    .._totalOldPrice = 0
    .._cardDiscount = 0
    .._saleDiscount = 0
    .._potentialCardDiscount = 0
    .._promoDiscount = 0
    .._firstOrderDiscount = 0
    .._firstOrderInfo = null
    .._finalTotal = 0
    .._freeItemsMap.clear()
    .._promoProducts = [];
}

Future<void> _loadCartCount(CartProvider p) async {
  await ApiService.loadCookies();
  await _loadLocalCart(p);

  final cartResult = await CartService.getItems();

  if (cartResult.isFailure) {
    AppLogger.warning(
      _logTag,
      'loadCartCount failed: ${cartResult.errorOrNull?.message}',
    );
    // Fallback: локальные данные
    p._totalCount = p._items.values.fold(0, (sum, qty) => sum + qty);
    p._loaded = true;
    _resolveCheckedIds(p);
    if (!p._disposed) p._notify();
    return;
  }

  final data = cartResult.valueOrNull?['data'];
  if (data is! Map) {
    p._loaded = true;
    _resolveCheckedIds(p);
    if (!p._disposed) p._notify();
    return;
  }

  final isAuthenticated = (data['is_authenticated'] as bool?) ?? false;
  final serverItems = (data['items'] as List<dynamic>?) ?? <dynamic>[];

  if (isAuthenticated && serverItems.isNotEmpty) {
    p._items.clear();
    p._details.clear();

    for (final item in serverItems) {
      if (item is! Map) continue;
      final pid = item['product_id'] as int;
      final qty = item['quantity'] as int;
      p._items[pid] = qty;
      p._details[pid] = Map<String, dynamic>.from(item);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_localCartKey);
  } else if (serverItems.isNotEmpty) {
    for (final item in serverItems) {
      if (item is! Map) continue;
      final pid = item['product_id'] as int;
      final localQty = p._items[pid] ?? 1;

      p._items[pid] = localQty;
      final merged = Map<String, dynamic>.from(item);
      merged['quantity'] = localQty;
      p._details[pid] = merged;
    }
  } else if (p._items.isNotEmpty && isAuthenticated) {
    final syncItems = p._items.entries
        .map((e) => {'product_id': e.key, 'quantity': e.value})
        .toList();

    // SSOT: CartService.syncCart
    final syncResult = await CartService.syncCart(syncItems);

    if (syncResult.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadCartCount/sync failed: ${syncResult.errorOrNull?.message}',
      );
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localCartKey);
    }
  }

  p._totalCount = p._items.values.fold(0, (sum, qty) => sum + qty);
  p._loaded = true;
  _resolveCheckedIds(p);
  await _saveToCache(p);

  if (!p._disposed) p._notify();
}

Future<void> _loadFullCart(CartProvider p) async {
  await _loadLocalCart(p);

  final cartResult = await CartService.getItems();

  if (cartResult.isFailure) {
    AppLogger.warning(
      _logTag,
      'loadFullCart failed: ${cartResult.errorOrNull?.message}',
    );
    // Fallback: оставляем локальные данные
    _resolveCheckedIds(p);
    if (p._items.isNotEmpty) {
      if (p._checkedIds.isNotEmpty) {
        await _loadPromotions(p, p._checkedIds.toList());
      } else {
        p._promoRequestSeq++;
        _resetSelectionTotals(p);
      }
      await _loadCardStatus(p);
    }
    p
      .._totalCount = p._items.values.fold(0, (sum, qty) => sum + qty)
      .._loaded = true
      .._fullyLoaded = true;
    await _saveToCache(p);
    p._notify();
    return;
  }

  final data = cartResult.valueOrNull?['data'];
  if (data is! Map) {
    _resolveCheckedIds(p);
    p
      .._loaded = true
      .._fullyLoaded = true
      .._notify();
    return;
  }

  final isAuthenticated = (data['is_authenticated'] as bool?) ?? false;
  final serverItems = (data['items'] as List<dynamic>?) ?? <dynamic>[];

  if (isAuthenticated && serverItems.isNotEmpty) {
    p._items.clear();
    p._details.clear();

    for (final item in serverItems) {
      if (item is! Map) continue;
      final pid = item['product_id'] as int;
      final qty = item['quantity'] as int;
      p._items[pid] = qty;
      p._details[pid] = Map<String, dynamic>.from(item);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_localCartKey);
  } else if (serverItems.isNotEmpty) {
    for (final item in serverItems) {
      if (item is! Map) continue;
      final pid = item['product_id'] as int;
      final localQty = p._items[pid] ?? 1;

      p._items[pid] = localQty;
      final merged = Map<String, dynamic>.from(item);
      merged['quantity'] = localQty;
      p._details[pid] = merged;
    }
  } else if (p._items.isNotEmpty && isAuthenticated) {
    // Защита от рекурсии: сервер пуст, локально есть — синхронизируем 1 раз.
    final syncItems = p._items.entries
        .map((e) => {'product_id': e.key, 'quantity': e.value})
        .toList();

    // SSOT: CartService.syncCart
    final syncResult = await CartService.syncCart(syncItems);

    if (syncResult.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadFullCart/sync failed: ${syncResult.errorOrNull?.message}',
      );
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localCartKey);
    }
  }

  p
    .._totalCount = p._items.values.fold(0, (sum, qty) => sum + qty)
    .._loaded = true
    .._fullyLoaded = true;
  _resolveCheckedIds(p);
  await _saveToCache(p);

  if (p._items.isNotEmpty) {
    await PromotionService.fetchActivePromotions();
    if (p._checkedIds.isNotEmpty) {
      await _loadPromotions(p, p._checkedIds.toList());
    } else {
      p._promoRequestSeq++;
      _resetSelectionTotals(p);
    }
  }

  await _loadCardStatus(p);

  p._notify();
}

Future<void> _loadCardStatus(CartProvider p) async {
  final status = await CartCardStatus.load();
  if (status == null) return;
  p._cardStatus = status;
  if (!p._disposed) p._notify();
}

Future<void> _syncFromServer(CartProvider p) async {
  if (p._items.isEmpty) return;

  final result = await CartService.getItems();

  if (result.isFailure) {
    AppLogger.warning(
      _logTag,
      'syncFromServer failed: ${result.errorOrNull?.message}',
    );
    return;
  }

  final data = result.valueOrNull?['data'];
  if (data is! Map) return;

  final serverItems = (data['items'] as List<dynamic>?) ?? <dynamic>[];

  p._items.clear();
  p._details.clear();

  for (final item in serverItems) {
    if (item is! Map) continue;
    final pid = item['product_id'] as int;
    final qty = item['quantity'] as int;
    p._items[pid] = qty;
    p._details[pid] = Map<String, dynamic>.from(item);
  }

  _resolveCheckedIds(p);

  p._totalCount = p._items.values.fold(0, (sum, qty) => sum + qty);
  await _saveToCache(p);

  if (p._items.isNotEmpty && p._checkedIds.isNotEmpty) {
    await _loadPromotions(p, p._checkedIds.toList());
  } else if (p._checkedIds.isEmpty) {
    p._promoRequestSeq++;
    _resetSelectionTotals(p);
  }

  await _loadCardStatus(p);

  if (!p._disposed) p._notify();
}

Future<void> _saveLocalCart(CartProvider p) async {
  await CartLocalStorage.save(_localCartKey, p._items, p._details);
}

Future<void> _loadLocalCart(CartProvider p) async {
  final data = await CartLocalStorage.load(_localCartKey);
  if (data == null) return;
  for (final item in data) {
    final pid = item['product_id'] as int?;
    final qty = item['quantity'] as int?;
    if (pid == null || qty == null) continue;
    p._items[pid] = qty;
    p._details[pid] = item;
  }
}

Future<void> _saveToCache(CartProvider p) async {
  final count = p._items.values.fold(0, (sum, qty) => sum + qty);
  await CartLocalStorage.saveCount('cached_cart_count', count);
  await _saveLocalCart(p);
}

void _reset(CartProvider p) {
  p
    .._promoRequestSeq += 1
    .._items.clear()
    .._details.clear()
    .._checkedIds.clear()
    .._selectionTouched = false
    .._loaded = false
    .._fullyLoaded = false
    .._totalPrice = 0
    .._totalOldPrice = 0
    .._saleDiscount = 0
    .._potentialCardDiscount = 0
    .._cardDiscount = 0
    .._promoDiscount = 0
    .._firstOrderDiscount = 0
    .._firstOrderInfo = null
    .._finalTotal = 0
    .._totalCount = 0
    .._hasCard = false
    .._cardStatus = null
    .._freeItemsMap.clear()
    .._promoProducts.clear();
  unawaited(_saveToCache(p));
  p._notify();
}
