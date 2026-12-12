import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/city_provider.dart';

/// Фейк CartProvider для widget-тестов (деньги: детерминированный finalTotal).
class FakeCart extends CartProvider {
  FakeCart(
    this._total, {
    this.checked,
    this.hasCard = false,
    this.qtys = const {},
  });
  final double _total;
  final List<int>? checked;
  @override
  final bool hasCard;
  final Map<int, int> qtys;
  @override
  double get finalTotal => _total;
  @override
  Set<int> get checkedIds => (checked ?? const [1]).toSet();
  @override
  int getQuantity(int productId) => qtys[productId] ?? 0;
}

/// Фейк CurrencyProvider (без prefs/сети): currency/rate/convert.
class FakeCurrency extends CurrencyProvider {
  FakeCurrency(this._code, this._rate);
  final String _code;
  final double _rate;
  @override
  String get currency => _code;
  @override
  double get rate => _rate;
  @override
  double convert(double rubAmount) => rubAmount / _rate;
}

/// Фейк CityProvider для widget-тестов (пороги доставки + deliveryInfo, без prefs/сети).
class FakeCity extends CityProvider {
  FakeCity({int ozonThreshold = 0, int otherThreshold = 0})
    : _ozon = ozonThreshold,
      _other = otherThreshold;

  final int _ozon;
  final int _other;

  /// Публичное поле info (вместо getter/setter-обёртки); deliveryInfo — override.
  DeliveryEstimate? info;

  @override
  int get ozonThreshold => _ozon;
  @override
  int get otherThreshold => _other;
  @override
  DeliveryEstimate? get deliveryInfo => info;
}
