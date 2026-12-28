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

part 'checkout/checkout_provider_delivery.dart';
part 'checkout/checkout_provider_totals.dart';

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

  void _notify() => notifyListeners();

  /// SSOT: delivery_data для initiate по текущему выбору (ПВЗ/курьер/магазин).
  Map<String, dynamic> _deliveryDataForInitiate() =>
      _deliveryDataForInitiateOf(this);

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
  void setDeliveryMethod(String method) => _setDeliveryMethodOf(this, method);

  /// Сброс доставки при смене города (перед setDeliveryMethod).
  /// Сервер — источник истины: старые _serverDelivery/ПВЗ/стоимость
  /// не должны попадать в initiate нового города (правило 127/128).
  void resetDeliveryForCity() => _resetDeliveryForCityOf(this);

  /// Установить стоимость доставки.
  void setDeliveryCost(double cost) => _setDeliveryCostOf(this, cost);

  /// Выбрать магазин (pickup-store).
  void setSelectedStore(Store store) => _setSelectedStoreOf(this, store);

  /// Выбрать пункт выдачи (pickup-point).
  void setSelectedPickupPoint(PickupPoint point) =>
      _setSelectedPickupPointOf(this, point);

  /// Курьер: отметить готовность.
  void setCourierReady({required bool ready}) =>
      _setCourierReadyOf(this, ready: ready);

  /// Установить адрес курьера.
  void setCourierAddress(String address) => _setCourierAddressOf(this, address);

  /// Установить данные курьера (адрес/дата/время/...).
  void setCourierData(Map<String, String> data) =>
      _setCourierDataOf(this, data);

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

  /// P1 server-totals: читает серверные данные из initiate (data).
  /// Если поля нет (старый бэкенд) — остаётся null, UI использует fallback.
  void setFromInitiate(Map<dynamic, dynamic> data) =>
      _setFromInitiateOf(this, data);
}
