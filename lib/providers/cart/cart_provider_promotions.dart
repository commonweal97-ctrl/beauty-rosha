// lib/providers/cart/cart_provider_promotions.dart
part of '../cart_provider.dart';

void _updateCardState(CartProvider p, bool newHasCard, double newCardDiscount) {
  p
    .._hasCard = newHasCard
    .._cardDiscount = newCardDiscount;
}

Future<void> _loadPromotions(CartProvider p, [List<int>? productIds]) async {
  final ids = productIds ?? p._items.keys.toList();
  if (ids.isEmpty) return;

  final seq = ++p._promoRequestSeq;
  final quantities = <String, int>{};
  for (final id in ids) {
    quantities[id.toString()] = p._items[id] ?? 1;
  }

  final promoData = await CartPromotions.load(ids, quantities);
  if (p._disposed || seq != p._promoRequestSeq) return;
  if (promoData == null) return;

  final pricesRaw = promoData['prices'];
  final applied = CartPromotions.apply(promoData);
  p
    .._totalPrice = applied['totalPrice'] as double
    .._totalOldPrice = applied['totalOldPrice'] as double
    .._saleDiscount = applied['saleDiscount'] as double
    .._potentialCardDiscount = applied['potentialCardDiscount'] as double
    .._promoDiscount = applied['promoDiscount'] as double
    .._firstOrderDiscount = applied['firstOrderDiscount'] as double
    .._firstOrderInfo = applied['firstOrderInfo'] as Map<String, dynamic>?
    .._finalTotal = applied['finalTotal'] as double
    .._totalCount = p._items.values.fold(0, (sum, qty) => sum + qty);
  _updateCardState(
    p,
    applied['hasCard'] as bool,
    applied['cardDiscount'] as double,
  );

  p._freeItemsMap.clear();
  final freeItemsRaw = applied['freeItems'];
  if (freeItemsRaw is List) {
    for (final fi in freeItemsRaw) {
      if (fi is! Map) continue;
      final pid = fi['product_id'] as int;
      p._freeItemsMap[pid] = (p._freeItemsMap[pid] ?? 0) + 1;
    }
  }

  final pp = applied['promoProducts'];
  if (pp is List) {
    p._promoProducts = pp
        .whereType<Map<String, dynamic>>()
        .map(Map<String, dynamic>.from)
        .toList();
  }

  if (pricesRaw is Map) {
    for (final entry in p._details.entries) {
      final pid = entry.key.toString();
      if (pricesRaw.containsKey(pid)) {
        final priceData = pricesRaw[pid];
        if (priceData is Map<String, dynamic>) {
          entry.value['price'] =
              ((priceData['price'] as num?) ?? (entry.value['price'] as num))
                  .toDouble();
          entry.value['sale_price'] = (priceData['sale_price'] as num?)
              ?.toDouble();
          entry.value['card_price'] = (priceData['card_price'] as num?)
              ?.toDouble();
          entry.value['price_display'] = priceData['price_display'];
          entry.value['free_qty'] = (priceData['free_qty'] as int?) ?? 0;
          entry.value['paid_qty'] =
              (priceData['paid_qty'] as int?) ??
              (entry.value['quantity'] as int);
          entry.value['total_with_promo'] =
              ((priceData['total_with_promo'] as num?) ?? 0).toDouble();
        }
      }
    }
  }

  if (p._hasCard && p._cardStatus == null) {
    await _loadCardStatus(p);
  }

  await _saveToCache(p);
  if (!p._disposed) p._notify();
}
