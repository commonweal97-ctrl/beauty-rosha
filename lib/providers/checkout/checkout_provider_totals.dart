// lib/providers/checkout/checkout_provider_totals.dart
part of '../checkout_provider.dart';

void _setFromInitiateOf(CheckoutProvider p, Map<dynamic, dynamic> data) {
  final t = data['total'];
  p._serverTotal = t is num ? t.toDouble() : null;
  final ba = data['bonus_available'];
  p._bonusAvailable = ba is num ? ba.toInt() : null;
  final bm = data['bonus_max'];
  p._bonusMax = bm is num ? bm.toInt() : null;
  final ma = data['methods_available'];
  p._methodsAvailable = ma is List
      ? ma.map((e) => e.toString()).toList()
      : null;
  final mm = data['methods_meta'];
  p._methodsMeta = mm is List
      ? mm
            .whereType<Map<dynamic, dynamic>>()
            .map(Map<String, dynamic>.from)
            .toList()
      : null;
  final lim = data['limits'];
  p._limits = lim is Map ? Map<String, dynamic>.from(lim) : null;
  final ins = data['installments'];
  p._installments = ins is Map ? Map<String, dynamic>.from(ins) : null;
  final sd = data['delivery'];
  final sdMap = sd is Map ? Map<String, dynamic>.from(sd) : null;
  p._serverDelivery = sdMap;
  // SSOT: сервер — источник доставки/адреса (initiate.delivery).
  // Гидратируем локальный выбор из серверного блока (fallback — локально).
  _hydrateFromServerDeliveryOf(p);
  p._notify();
}

void _hydrateFromServerDeliveryOf(CheckoutProvider p) {
  final sd = p._serverDelivery;
  if (sd == null) return;

  final method = sd['method'];
  if (method is String && method.isNotEmpty) {
    p._deliveryMethod = method;
  }

  final pointRaw = sd['point'];
  if (p._deliveryMethod == 'pickup-point' &&
      pointRaw is Map &&
      pointRaw.isNotEmpty) {
    p._selectedPickupPoint = PickupPoint.fromJson(
      Map<String, dynamic>.from(pointRaw),
    );
  }

  final ddRaw = sd['delivery_data'];
  final dd = ddRaw is Map ? Map<String, dynamic>.from(ddRaw) : null;

  if (p._deliveryMethod == 'pickup-store' && dd != null) {
    final storeId = asInt(dd['store_id']) ?? 0;
    if (storeId > 0 &&
        (p._selectedStore == null || p._selectedStore!.id == 0)) {
      p._selectedStore = Store.fromJson(<String, dynamic>{
        'id': storeId,
        'name': dd['name'] ?? '',
        'address': dd['address'] ?? sd['address'] ?? '',
      });
    }
  }

  if (p._deliveryMethod == 'courier') {
    final addr = sd['address'];
    if (addr is String && addr.isNotEmpty) {
      p._courierAddress = addr;
    }
    if (dd != null) {
      p._courierData = dd.map((k, v) => MapEntry(k, v as String? ?? ''));
    }
  }
}
