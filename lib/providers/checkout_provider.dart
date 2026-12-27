// lib/providers/checkout_provider.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/order_contract.dart';
import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:beauty_rosha/models/store.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/crashlytics_service.dart';
import 'package:beauty_rosha/services/orders_api.dart';
import 'package:material_ui/material_ui.dart';

/// Провайдер checkout: черновик заказа (ensureDraft), доставка, оплата,
/// server-totals (total/bonus/methods/limits).
class CheckoutProvider extends ChangeNotifier {
  /// Лог-тег провайдера.
  static const _logTag = 'CheckoutProvider';

  int? _orderId;
  double _cartTotal = 0;

  String? _deliveryMethod = 'pickup-store';
  double _deliveryCost = 0;
  String _paymentMethod = 'card';
  Store? _selectedStore;
  PickupPoint? _selectedPickupPoint;
  double _bonusAmount = 0;
  List<int> _lastProductIds = <int>[];
  List<Map<String, dynamic>>? _lastItems;
  // Серверные данные (P1 server-totals): если есть — приоритет
  // над локальным расчётом.
  double? _serverTotal;
  int? _bonusAvailable;
  int? _bonusMax;
  List<String>? _methodsAvailable;
  List<Map<String, dynamic>>? _methodsMeta;
  Map<String, dynamic>? _installments;
  Map<String, dynamic>? _limits;
  Map<String, dynamic>? _serverDelivery;
  Map<String, dynamic>? _orderData;
  bool _courierReady = false;
  String _courierAddress = '';
  Map<String, String> _courierData = {};

  /// Текущий ID черновика заказа (null — ещё не создан).
  int? get orderId => _orderId;

  /// Способ доставки (pickup-store / pickup-point / courier).
  String get deliveryMethod => _deliveryMethod ?? 'pickup-store';

  /// Стоимость доставки (RUB).
  double get deliveryCost => _deliveryCost;

  /// SSOT: delivery.cost с сервера (summary.delivery) приоритет;
  /// fallback — локальный _deliveryCost.
  double get effectiveDeliveryCost {
    final c = _serverDelivery?['cost'];
    if (c is num) return c.toDouble();
    return _deliveryCost;
  }

  /// Способ оплаты (card / split / podeli / cod / ...).
  String get paymentMethod => _paymentMethod;

  /// Выбранный магазин (pickup-store).
  Store? get selectedStore => _selectedStore;

  /// Выбранный пункт выдачи (pickup-point).
  PickupPoint? get selectedPickupPoint => _selectedPickupPoint;

  /// Сумма списания бонусов (RUB).
  double get bonusAmount => _bonusAmount;

  /// Server-totals: total с сервера (приоритет над локальным).
  double? get serverTotal => _serverTotal;

  /// Server-totals: доступные бонусы (RUB).
  int? get bonusAvailable => _bonusAvailable;

  /// Server-totals: максимум списания бонусов (RUB, summary.bonus_max).
  int? get bonusMax => _bonusMax;

  /// Server-totals: доступные методы оплаты.
  List<String>? get methodsAvailable => _methodsAvailable;

  /// Server-totals: методы оплаты с available/reason (SSOT DTO, Шаг 3).
  List<Map<String, dynamic>>? get methodsMeta => _methodsMeta;

  /// SSOT: график платежей Подели/Сплит с сервера (count/amount/amounts/dates).
  Map<String, dynamic>? get installments => _installments;

  /// Server-totals: лимиты (podeli_max/split_max).
  Map<String, dynamic>? get limits => _limits;

  /// Server-totals: delivery DTO {cost, free_threshold, provider, is_free}.
  /// SSOT (Шаг 4 ARCH_PLAN).
  Map<String, dynamic>? get serverDelivery => _serverDelivery;

  /// Данные заказа (detail).
  Map<String, dynamic>? get orderData => _orderData;

  /// Курьер: готов (адрес валиден).
  bool get courierReady => _courierReady;

  /// Курьер: адрес.
  String get courierAddress => _courierAddress;

  /// Курьер: данные (дата/время/подъезд/...).
  Map<String, String> get courierData => _courierData;

  /// Инициализация от deep-link (orderId): загрузка данных заказа.
  void init(int orderId) {
    _orderId = orderId;

    CrashlyticsService.log('Checkout started: order $orderId');

    unawaited(_loadOrderData());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_deliveryMethod == 'pickup-point') {
        unawaited(_refreshPickupPointCost());
      }
    });
  }

  /// Единственная точка initiate (мега-правило: сервер — источник логики).
  /// productIds — из cart.checkedIds / productId / crossSellId.
  /// Идемпотентно: если _orderId есть и forceRecalc=false — no-op.

  Future<bool> ensureDraft(
    List<int> productIds, {
    List<Map<String, dynamic>>? items,
    bool forceRecalc = false,
  }) async {
    if (productIds.isEmpty) return false;
    final ids = List<int>.unmodifiable(productIds);
    final normalizedItems = items == null
        ? null
        : List<Map<String, dynamic>>.unmodifiable(
            items
                .where((item) {
                  final pid = item['product_id'];
                  return pid is num && ids.contains(pid.toInt());
                })
                .map(Map<String, dynamic>.from),
          );
    final prevKey = _lastProductIds.join(',');
    final newKey = ids.join(',');
    _lastProductIds = ids;
    // Не тащим items прошлого заказа: при пустой корзине бэкенд может
    // использовать их как fallback и собрать черновик не из того выбора.
    _lastItems = normalizedItems;
    if (_orderId != null && !forceRecalc && prevKey == newKey) return true;

    // SSOT: items (product_id + quantity) передаёт вызывающий
    // (cart.checkedIds),
    // сервер строит черновик, если cart_items пуст
    // (после cleanup/повторный checkout).
    // SSOT (правило 127): черновик хранит выбор доставки;
    // сервер пересчитывает cost
    final dm = _deliveryMethod ?? 'pickup-store';
    final dd = _deliveryDataForInitiate();
    final result = await ApiService.post('/api/orders/initiate', {
      'product_ids': ids,
      if (normalizedItems != null) 'items': normalizedItems,
      'payment_method': _paymentMethod,
      'delivery_method': dm,
      if (dd.isNotEmpty) 'delivery_data': dd,
      'delivery_cost': effectiveDeliveryCost,
      'bonus_amount': _bonusAmount,
      if (forceRecalc) 'force_recalc': true,
    });
    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'ensureDraft failed: ${result.errorOrNull?.message}',
      );
      return false;
    }
    final map = result.valueOrNull;
    final data = map?['data'];
    if (data is! Map) return false;

    setFromInitiate(data);
    final id = extractOrderId(map);
    if (id == null) return false;
    _orderId = id;
    notifyListeners();
    return true;
  }

  /// SSOT: delivery_data для initiate по текущему выбору (ПВЗ/курьер/магазин).
  Map<String, dynamic> _deliveryDataForInitiate() {
    final method = _deliveryMethod ?? 'pickup-store';
    if (method == 'pickup-point' && _selectedPickupPoint != null) {
      final p = _selectedPickupPoint!;
      return <String, dynamic>{
        'point_id': p.id,
        'provider': p.provider,
        'name': p.name,
        'address': p.address,
      };
    }
    if (method == 'courier') {
      final d = <String, dynamic>{}..addAll(_courierData);
      if (_courierAddress.isNotEmpty) d['address'] = _courierAddress;
      return d;
    }
    if (method == 'pickup-store' && _selectedStore != null) {
      final s = _selectedStore!;
      return <String, dynamic>{
        'store_id': s.id,
        'name': s.name,
        'address': s.address,
      };
    }
    return <String, dynamic>{};
  }

  /// Перезагрузка данных заказа (после PRICE_CHANGED).
  Future<void> reload() async {
    if (_orderId == null) return;

    unawaited(CrashlyticsService.log('Checkout reload: order $_orderId'));

    try {
      await _loadOrderData();

      if (_deliveryMethod == 'pickup-point' && _selectedPickupPoint != null) {
        await _refreshPickupPointCost();
      }

      notifyListeners();
    } on Exception catch (e, stackTrace) {
      await CrashlyticsService.recordError(
        e,
        stackTrace,
        reason: 'Checkout reload failed',
      );
    }
  }

  Future<void> _loadOrderData() async {
    if (_orderId == null) return;

    // SSOT: OrdersApi.detail (Result<List<Map>>)
    final result = await OrdersApi.detail(_orderId!);

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadOrderData($_orderId) failed: ${result.errorOrNull?.message}',
      );
      await CrashlyticsService.recordError(
        result.errorOrNull!,
        result.errorOrNull?.stackTrace ?? StackTrace.current,
        reason: 'Order data load failed',
      );
      return;
    }

    final data = result.valueOrNull;

    // OrdersApi.detail возвращает List (непустой) — берём первый элемент.
    if (data != null && data.isNotEmpty) {
      _orderData = Map<String, dynamic>.from(data.first);
    } else {
      _orderData = null;
    }

    unawaited(CrashlyticsService.log('Order data loaded: $_orderId'));
    notifyListeners();
  }

  /// Обновить сумму корзины (для расчёта доставки ПВЗ).
  void updateCartTotal(double cartTotal) {
    if (cartTotal <= 0) return;
    if (_cartTotal == cartTotal && _selectedPickupPoint != null) return;
    _cartTotal = cartTotal;

    if (_deliveryMethod == 'pickup-point') {
      unawaited(_refreshPickupPointCost());
    }
  }

  Future<void> _refreshPickupPointCost() async {
    final url = '/api/pickup/selected?cart_total=$_cartTotal';
    final result = await ApiService.get(url);

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'refreshPickupPointCost failed: ${result.errorOrNull?.message}',
      );
      await CrashlyticsService.recordError(
        result.errorOrNull!,
        result.errorOrNull?.stackTrace ?? StackTrace.current,
        reason: 'Pickup point cost refresh failed',
      );
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return;

    final point = PickupPoint.fromJson(Map<String, dynamic>.from(data));
    _selectedPickupPoint = point;
    _deliveryCost = point.deliveryCost;
    notifyListeners();
  }

  /// Выбрать способ доставки.
  void setDeliveryMethod(String method) {
    if (_deliveryMethod == method) return;
    _deliveryMethod = method;

    CrashlyticsService.log('Delivery method selected: $method');

    // SSOT: _serverDelivery устарел при смене метода — сбрасываем,
    // чтобы effectiveDeliveryCost не взял cost прошлого города/ПВЗ
    // (баг: Воронеж ПВЗ 310 -> Брянск pickup-store, total не обновлялся).
    _serverDelivery = null;

    if (method == 'pickup-store') {
      _deliveryCost = 0;
      _selectedPickupPoint = null;
    } else if (method == 'pickup-point') {
      unawaited(_refreshPickupPointCost());
    } else if (method == 'courier') {
      _deliveryCost = 0;
    }

    notifyListeners();

    // SSOT: serverTotal пересчитать (delivery_cost) при смене доставки
    if (_orderId != null && _lastProductIds.isNotEmpty) {
      unawaited(
        ensureDraft(_lastProductIds, items: _lastItems, forceRecalc: true),
      );
    }

    // Fire-and-forget: не блокируем UI
    ApiService.post('/api/delivery/save-method', {'method': method}).then((
      result,
    ) {
      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'save-method($method) failed: ${result.errorOrNull?.message}',
        );
      }
    });
  }

  /// Сброс доставки при смене города (перед setDeliveryMethod).
  /// Сервер — источник истины: старые _serverDelivery/ПВЗ/стоимость
  /// не должны попадать в initiate нового города (правило 127/128).
  void resetDeliveryForCity() {
    _serverDelivery = null;
    _selectedPickupPoint = null;
    _selectedStore = null;
    _deliveryCost = 0;
    _deliveryMethod = null;
    notifyListeners();
  }

  /// Установить стоимость доставки.
  void setDeliveryCost(double cost) {
    if (_deliveryCost == cost) return;
    _deliveryCost = cost;
    notifyListeners();

    // SSOT: serverTotal пересчитать (delivery_cost)
    if (_orderId != null && _lastProductIds.isNotEmpty) {
      unawaited(
        ensureDraft(_lastProductIds, items: _lastItems, forceRecalc: true),
      );
    }
  }

  /// Выбрать способ оплаты.
  void setPaymentMethod(String method) {
    if (_paymentMethod == method) return;
    _paymentMethod = method;

    CrashlyticsService.log('Payment method selected: $method');

    notifyListeners();

    // Fire-and-forget
    ApiService.post('/api/checkout/save-payment-method', {
      'method': method,
    }).then((result) {
      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'save-payment-method($method) failed: '
          '${result.errorOrNull?.message}',
        );
      }
    });
  }

  /// Выбрать магазин (pickup-store).
  void setSelectedStore(Store store) {
    _selectedStore = store;

    CrashlyticsService.log('Store selected: ${store.id} - ${store.name}');

    notifyListeners();

    // SSOT: serverTotal пересчитать при выборе магазина
    if (_orderId != null && _lastProductIds.isNotEmpty) {
      unawaited(
        ensureDraft(_lastProductIds, items: _lastItems, forceRecalc: true),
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
          _logTag,
          'save-store(${store.id}) failed: ${result.errorOrNull?.message}',
        );
      }
    });
  }

  /// Выбрать пункт выдачи (pickup-point).
  void setSelectedPickupPoint(PickupPoint point) {
    _selectedPickupPoint = point;
    _deliveryCost = point.deliveryCost;
    // SSOT: _serverDelivery устарел после выбора ПВЗ — сбрасываем
    // чтобы effectiveDeliveryCost взял свежий _deliveryCost (250 для 5Post).
    _serverDelivery = null;

    CrashlyticsService.log('Pickup point selected: ${point.id}');

    notifyListeners();

    // SSOT: serverTotal пересчитать (delivery_cost) при смене доставки
    if (_orderId != null && _lastProductIds.isNotEmpty) {
      unawaited(
        ensureDraft(_lastProductIds, items: _lastItems, forceRecalc: true),
      );
    }
  }

  /// Пересчёт total с бонусами на сервере (initiate с bonus_amount).
  /// Вызывается после [setBonusAmount] — бонусы должны попасть в serverTotal.
  Future<void> recalcWithBonus({
    List<int>? productIds,
    List<Map<String, dynamic>>? items,
  }) async {
    final ids = productIds ?? _lastProductIds;
    if (ids.isEmpty) return;
    await ensureDraft(ids, items: items ?? _lastItems, forceRecalc: true);
  }

  /// Установить сумму списания бонусов (RUB).
  void setBonusAmount(double amount) {
    _bonusAmount = amount;

    CrashlyticsService.log('Bonus amount set: $amount');

    notifyListeners();
  }

  /// Курьер: отметить готовность.
  void setCourierReady({required bool ready}) {
    _courierReady = ready;
    notifyListeners();
  }

  /// Установить адрес курьера.
  void setCourierAddress(String address) {
    _courierAddress = address;
    _courierData['address'] = address;
    notifyListeners();
  }

  /// Установить данные курьера (адрес/дата/время/...).
  void setCourierData(Map<String, String> data) {
    _courierData = Map<String, String>.from(data);
    _courierAddress = data['address'] ?? _courierAddress;
    _courierReady = _courierAddress.length > 3;

    CrashlyticsService.log(
      'Courier data set: address length ${_courierAddress.length}',
    );

    notifyListeners();

    // SSOT: serverTotal пересчитать (курьер — адрес/дата влияют на cost)
    if (_orderId != null && _lastProductIds.isNotEmpty) {
      unawaited(
        ensureDraft(_lastProductIds, items: _lastItems, forceRecalc: true),
      );
    }
  }

  /// P1 server-totals: читает серверные данные из initiate (data).
  /// Если поля нет (старый бэкенд) — остаётся null, UI использует fallback.
  void setFromInitiate(Map<dynamic, dynamic> data) {
    final t = data['total'];
    _serverTotal = t is num ? t.toDouble() : null;
    final ba = data['bonus_available'];
    _bonusAvailable = ba is num ? ba.toInt() : null;
    final bm = data['bonus_max'];
    _bonusMax = bm is num ? bm.toInt() : null;
    final ma = data['methods_available'];
    _methodsAvailable = ma is List
        ? ma.map((e) => e.toString()).toList()
        : null;
    final mm = data['methods_meta'];
    _methodsMeta = mm is List
        ? mm
              .whereType<Map<dynamic, dynamic>>()
              .map(Map<String, dynamic>.from)
              .toList()
        : null;
    final lim = data['limits'];
    _limits = lim is Map ? Map<String, dynamic>.from(lim) : null;
    final ins = data['installments'];
    _installments = ins is Map ? Map<String, dynamic>.from(ins) : null;
    final sd = data['delivery'];
    final sdMap = sd is Map ? Map<String, dynamic>.from(sd) : null;
    _serverDelivery = sdMap;
    // SSOT: сервер — источник доставки/адреса (initiate.delivery).
    // Гидратируем локальный выбор из серверного блока (fallback — локально).
    _hydrateFromServerDelivery();
    notifyListeners();
  }

  /// Гидратация выбора доставки из серверного `delivery` (SSOT).
  /// Не затирает локально выбранное, если сервер не прислал метод/точку.
  void _hydrateFromServerDelivery() {
    final sd = _serverDelivery;
    if (sd == null) return;

    final method = sd['method'];
    if (method is String && method.isNotEmpty) {
      _deliveryMethod = method;
    }

    final pointRaw = sd['point'];
    if (_deliveryMethod == 'pickup-point' &&
        pointRaw is Map &&
        pointRaw.isNotEmpty) {
      _selectedPickupPoint = PickupPoint.fromJson(
        Map<String, dynamic>.from(pointRaw),
      );
    }

    final ddRaw = sd['delivery_data'];
    final dd = ddRaw is Map ? Map<String, dynamic>.from(ddRaw) : null;

    if (_deliveryMethod == 'pickup-store' && dd != null) {
      final storeId = asInt(dd['store_id']) ?? 0;
      if (storeId > 0 && (_selectedStore == null || _selectedStore!.id == 0)) {
        _selectedStore = Store.fromJson(<String, dynamic>{
          'id': storeId,
          'name': dd['name'] ?? '',
          'address': dd['address'] ?? sd['address'] ?? '',
        });
      }
    }

    if (_deliveryMethod == 'courier') {
      final addr = sd['address'];
      if (addr is String && addr.isNotEmpty) {
        _courierAddress = addr;
      }
      if (dd != null) {
        _courierData = dd.map((k, v) => MapEntry(k, v as String? ?? ''));
      }
    }
  }
}
