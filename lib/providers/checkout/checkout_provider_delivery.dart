// lib/providers/checkout/checkout_provider_delivery.dart
part of '../checkout_provider.dart';

Map<String, dynamic> _deliveryDataForInitiateOf(CheckoutProvider p) {
  final method = p._deliveryMethod ?? 'pickup-store';
  if (method == 'pickup-point' && p._selectedPickupPoint != null) {
    final point = p._selectedPickupPoint!;
    return <String, dynamic>{
      'point_id': point.id,
      'provider': point.provider,
      'name': point.name,
      'address': point.address,
    };
  }
  if (method == 'courier') {
    final d = <String, dynamic>{}..addAll(p._courierData);
    if (p._courierAddress.isNotEmpty) d['address'] = p._courierAddress;
    return d;
  }
  if (method == 'pickup-store' && p._selectedStore != null) {
    final s = p._selectedStore!;
    return <String, dynamic>{
      'store_id': s.id,
      'name': s.name,
      'address': s.address,
    };
  }
  return <String, dynamic>{};
}

void _setDeliveryMethodOf(CheckoutProvider p, String method) {
  if (p._deliveryMethod == method) return;
  p._deliveryMethod = method;

  CrashlyticsService.log('Delivery method selected: $method');

  // SSOT: _serverDelivery устарел при смене метода — сбрасываем,
  // чтобы effectiveDeliveryCost не взял cost прошлого города/ПВЗ
  // (баг: Воронеж ПВЗ 310 -> Брянск pickup-store, total не обновлялся).
  p._serverDelivery = null;

  if (method == 'pickup-store') {
    p
      .._deliveryCost = 0
      .._selectedPickupPoint = null;
  } else if (method == 'pickup-point') {
    unawaited(p._refreshPickupPointCost());
  } else if (method == 'courier') {
    p._deliveryCost = 0;
  }

  p._notify();

  // SSOT: serverTotal пересчитать (delivery_cost) при смене доставки
  if (p._orderId != null && p._lastProductIds.isNotEmpty) {
    unawaited(
      p.ensureDraft(p._lastProductIds, items: p._lastItems, forceRecalc: true),
    );
  }

  // Fire-and-forget: не блокируем UI
  ApiService.post('/api/delivery/save-method', {'method': method}).then((
    result,
  ) {
    if (result.isFailure) {
      AppLogger.warning(
        CheckoutProvider._logTag,
        'save-method($method) failed: ${result.errorOrNull?.message}',
      );
    }
  });
}

void _resetDeliveryForCityOf(CheckoutProvider p) {
  p
    .._serverDelivery = null
    .._selectedPickupPoint = null
    .._selectedStore = null
    .._deliveryCost = 0
    .._deliveryMethod = null
    .._notify();
}

void _setDeliveryCostOf(CheckoutProvider p, double cost) {
  if (p._deliveryCost == cost) return;
  p
    .._deliveryCost = cost
    .._notify();

  // SSOT: serverTotal пересчитать (delivery_cost)
  if (p._orderId != null && p._lastProductIds.isNotEmpty) {
    unawaited(
      p.ensureDraft(p._lastProductIds, items: p._lastItems, forceRecalc: true),
    );
  }
}

void _setSelectedStoreOf(CheckoutProvider p, Store store) {
  p._selectedStore = store;

  CrashlyticsService.log('Store selected: ${store.id} - ${store.name}');

  p._notify();

  // SSOT: serverTotal пересчитать при выборе магазина
  if (p._orderId != null && p._lastProductIds.isNotEmpty) {
    unawaited(
      p.ensureDraft(p._lastProductIds, items: p._lastItems, forceRecalc: true),
    );
  }

  // Fire-and-forget
  ApiService.post('/api/delivery/save-store', {
    'store_id': store.id,
    'name': store.name,
    'address': store.address,
  }).then((result) {
    if (result.isFailure) {
      AppLogger.warning(
        CheckoutProvider._logTag,
        'save-store(${store.id}) failed: ${result.errorOrNull?.message}',
      );
    }
  });
}

void _setSelectedPickupPointOf(CheckoutProvider p, PickupPoint point) {
  // SSOT: _serverDelivery устарел после выбора ПВЗ — сбрасываем
  // чтобы effectiveDeliveryCost взял свежий _deliveryCost (250 для 5Post).
  p
    .._selectedPickupPoint = point
    .._deliveryCost = point.deliveryCost
    .._serverDelivery = null;

  CrashlyticsService.log('Pickup point selected: ${point.id}');

  p._notify();

  // SSOT: serverTotal пересчитать (delivery_cost) при смене доставки
  if (p._orderId != null && p._lastProductIds.isNotEmpty) {
    unawaited(
      p.ensureDraft(p._lastProductIds, items: p._lastItems, forceRecalc: true),
    );
  }
}

void _setCourierReadyOf(CheckoutProvider p, {required bool ready}) {
  p
    .._courierReady = ready
    .._notify();
}

void _setCourierAddressOf(CheckoutProvider p, String address) {
  p
    .._courierAddress = address
    .._courierData['address'] = address
    .._notify();
}

void _setCourierDataOf(CheckoutProvider p, Map<String, String> data) {
  p
    .._courierData = Map<String, String>.from(data)
    .._courierAddress = data['address'] ?? p._courierAddress
    .._courierReady = p._courierAddress.length > 3;

  CrashlyticsService.log(
    'Courier data set: address length ${p._courierAddress.length}',
  );

  p._notify();

  // SSOT: serverTotal пересчитать (курьер — адрес/дата влияют на cost)
  if (p._orderId != null && p._lastProductIds.isNotEmpty) {
    unawaited(
      p.ensureDraft(p._lastProductIds, items: p._lastItems, forceRecalc: true),
    );
  }
}
