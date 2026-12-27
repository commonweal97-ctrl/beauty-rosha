import 'package:beauty_rosha/core/bonus_rate.dart';
import 'package:beauty_rosha/models/banner.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/banner_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/menu_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/providers/profile_refresh_provider.dart';
import 'package:beauty_rosha/providers/rateable_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/providers/support_badge_provider.dart';
import 'package:beauty_rosha/providers/waitlist_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/services/geolocation_service.dart';
import 'package:geolocator/geolocator.dart';

/// Фейк CartProvider для widget-тестов (деньги: детерминированный finalTotal).
class FakeCart extends CartProvider {
  FakeCart(
    this._total, {
    this.checked,
    this.hasCard = false,
    this.qtys = const {},
    Map<int, int>? items,
  }) : _items = items ?? {};
  final double _total;
  final List<int>? checked;
  @override
  final bool hasCard;
  final Map<int, int> qtys;
  final Map<int, int> _items;
  final List<int> removed = [];

  Map<int, Map<String, dynamic>> detailsMap = {};
  double totalOldPriceValue = 0;
  double totalPriceValue = 0;
  double cardDiscountValue = 0;
  double saleDiscountValue = 0;
  double potentialCardDiscountValue = 0;
  String? cardStatusValue;
  Map<String, dynamic>? firstOrderInfoValue;
  double promoDiscountValue = 0;
  double firstOrderDiscountValue = 0;
  @override
  double get totalOldPrice => totalOldPriceValue;
  @override
  double get totalPrice => totalPriceValue;
  @override
  double get cardDiscount => cardDiscountValue;
  @override
  String? get cardStatus => cardStatusValue;
  @override
  Map<String, dynamic>? get firstOrderInfo => firstOrderInfoValue;
  @override
  double get saleDiscount => saleDiscountValue;
  @override
  double get potentialCardDiscount => potentialCardDiscountValue;
  @override
  double get promoDiscount => promoDiscountValue;
  @override
  double get firstOrderDiscount => firstOrderDiscountValue;
  bool loadedValue = true;
  @override
  Map<int, int> get items => _items;
  @override
  Map<int, Map<String, dynamic>> get details => detailsMap;
  @override
  bool get loaded => loadedValue;
  @override
  bool isItemChecked(int productId) =>
      (checked ?? const [1]).contains(productId);
  @override
  double get finalTotal => _total;
  @override
  Set<int> get checkedIds => (checked ?? const [1]).toSet();
  @override
  List<Map<String, dynamic>> itemsPayload(List<int> ids) {
    return [
      for (final id in ids)
        {
          'product_id': id,
          'quantity':
              _items[id] ?? (detailsMap[id]?['quantity'] as num?)?.toInt() ?? 1,
        },
    ];
  }

  @override
  int getQuantity(int productId) => qtys[productId] ?? 0;
  @override
  bool get isFullyLoaded => true;

  final List<({Map<String, dynamic> product, int qty})> addedFull = [];
  @override
  void addItemFull(Map<String, dynamic> productData, int quantity) {
    addedFull.add((product: productData, qty: quantity));
    _items[productData['id'] as int? ?? 0] = quantity;
    notifyListeners();
  }

  @override
  Future<void> removeItem(int productId) async {
    removed.add(productId);
    _items.remove(productId);
    notifyListeners();
  }

  /// Записывает вызовы removeMultiple (диалог «Удалить выбранные?»).
  final List<List<int>> removedMultiple = [];

  @override
  Future<void> removeMultiple(List<int> ids) async {
    removedMultiple.add(List<int>.from(ids));
    for (final id in ids) {
      _items.remove(id);
    }
    notifyListeners();
  }
}

class FakeAuth extends AuthProvider {
  FakeAuth({this.isLoggedIn = false});
  @override
  bool isLoggedIn;
  int logoutCount = 0;
  int setLoggedInCount = 0;
  @override
  Future<void> logout() async {
    logoutCount++;
  }

  @override
  void setLoggedIn({
    required bool isLoggedIn,
    int? userId,
    String? name,
    String? phone,
    String? email,
    String? token,
  }) {
    setLoggedInCount++;
    this.isLoggedIn = isLoggedIn;
    super.setLoggedIn(
      isLoggedIn: isLoggedIn,
      userId: userId,
      name: name,
      phone: phone,
      email: email,
      token: token,
    );
  }
}

class FakeBonus extends BonusProvider {
  FakeBonus({
    this.balanceValue = 0,
    this.bonusRateValue,
    this.historyValue = const [],
    this.expiringBatchesValue = const [],
    this.isHistoryLoadingValue = false,
    this.hasMoreHistoryValue = false,
    this.totalHistoryValue = 0,
  });
  final int balanceValue;
  final BonusRate? bonusRateValue;
  final List<Map<String, dynamic>> historyValue;
  final List<Map<String, dynamic>> expiringBatchesValue;
  final bool isHistoryLoadingValue;
  final bool hasMoreHistoryValue;
  final int totalHistoryValue;
  int loadHistoryCalls = 0;
  int loadExpiringCalls = 0;
  @override
  int get balance => balanceValue;
  @override
  BonusRate? get bonusRate => bonusRateValue;
  @override
  bool get isLoaded => true;
  @override
  List<Map<String, dynamic>> get history => historyValue;
  @override
  List<Map<String, dynamic>> get expiringBatches => expiringBatchesValue;
  @override
  bool get isHistoryLoading => isHistoryLoadingValue;
  @override
  bool get hasMoreHistory => hasMoreHistoryValue;
  @override
  int get totalHistory => totalHistoryValue;
  @override
  Future<void> loadBalance({bool forceRefresh = false}) async {}
  @override
  Future<void> loadHistory({bool forceRefresh = false}) async {
    loadHistoryCalls++;
  }

  @override
  Future<void> loadExpiringBatches({bool forceRefresh = false}) async {
    loadExpiringCalls++;
  }
}

class FakeFavoriteBrands extends FavoriteBrandsProvider {
  @override
  Future<void> checkBatch(List<int> brandIds) async {}
}

class FakeSupportBadge extends SupportBadgeProvider {
  FakeSupportBadge({this.countValue = 0});
  final int countValue;
  @override
  int get unreadCount => countValue;
  @override
  Future<void> markAsRead() async {}
}

class FakeWishlist extends WishlistProvider {
  FakeWishlist({this.inWishlist = const {}});
  final Set<int> inWishlist;
  final List<int> wishlistToggles = [];
  @override
  bool isInWishlist(int productId) => inWishlist.contains(productId);
  @override
  Future<void> toggle(int productId) async {
    wishlistToggles.add(productId);
  }

  @override
  Future<void> checkBatch(List<int> productIds) async {}

  int loadCountCalls = 0;
  @override
  Future<void> loadCount() async {
    loadCountCalls++;
  }
}

class FakeNotification extends NotificationProvider {
  @override
  Future<void> loadUnreadCount({bool forceRefresh = false}) async {}
  @override
  int get unreadCount => 0;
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
  /// Публичное поле info (вместо getter/setter-обёртки); deliveryInfo — override.
  DeliveryEstimate? info;

  /// SSOT: серверный delivery_progress (для тестов прогресс-бара).
  DeliveryProgress? progressOverride;

  @override
  DeliveryProgress? get deliveryProgress => progressOverride;

  @override
  DeliveryEstimate? get deliveryInfo => info;

  /// Город (override, default 'Брянск').
  String cityOverride = 'Брянск';
  @override
  String get city => cityOverride;

  /// Записи вызовов setCity (для тестов CityPicker).
  final List<({String city, String country, String region})> citySelections =
      [];
  @override
  Future<void> setCity(
    String city,
    String country, {
    String region = '',
  }) async {
    citySelections.add((city: city, country: country, region: region));
    cityOverride = city;
    notifyListeners();
  }

  /// no-op: loadDeliveryInfo не должен ходить в сеть.
  @override
  Future<void> loadDeliveryInfo() async {}
}

/// Фейк SearchProvider для CatalogScreen (без сети/prefs).
class FakeSearch extends SearchProvider {
  FakeSearch() : super(autoLoad: false);
}

/// Фейк RateableProvider (ProductCard читает через Consumer2): без сети.
class FakeRateable extends RateableProvider {
  @override
  bool canRate(int productId) => false;
}

/// Фейк ProfileRefreshProvider (profile_screen: read().refresh ставит флаг).
class FakeProfileRefresh extends ProfileRefreshProvider {
  int refreshCount = 0;
  @override
  void requestRefresh() {
    refreshCount++;
    super.requestRefresh();
  }
}

/// Фейк ProfileRecommendationProvider (без сети).
class FakeProfileRecommendation extends ProfileRecommendationProvider {
  @override
  Future<void> refresh() async {}
}

/// Фейк WaitlistProvider (без сети).
class FakeWaitlist extends WaitlistProvider {
  @override
  int get count => 0;
  @override
  Future<void> loadCount() async {}
}

/// Фейк OrderRefreshProvider (OrderPreview читает: notifyOrderChanged).
class FakeOrderRefresh extends OrderRefreshProvider {
  int notified = 0;
  @override
  void notifyOrderChanged() {
    notified++;
    super.notifyOrderChanged();
  }
}

/// Фейк CheckoutProvider (без сети; все геттеры с дефолтами).
class FakeCheckout extends CheckoutProvider {
  String _dm = 'courier';
  String _pm = 'card';
  double deliveryCostValue = 0;
  double? _st;
  double? serverTotalValue;
  int? bonusMaxValue;
  List<Map<String, dynamic>>? methodsMetaValue;
  int initCalls = 0;
  final List<double> cartTotals = [];
  @override
  void init(int orderId) {
    initCalls++;
  }

  @override
  String get deliveryMethod => _dm;
  @override
  String get paymentMethod => _pm;
  @override
  double get deliveryCost => deliveryCostValue;
  @override
  double? get serverTotal => serverTotalValue ?? _st ?? super.serverTotal;

  @override
  int? get bonusMax => bonusMaxValue;

  @override
  List<Map<String, dynamic>>? get methodsMeta => methodsMetaValue;
  @override
  void setDeliveryMethod(String method) {
    _dm = method;
    notifyListeners();
  }

  @override
  void setPaymentMethod(String method) {
    _pm = method;
    notifyListeners();
  }

  final List<double> bonusAmounts = [];
  Map<String, String> courierDataValue = {};
  String courierAddressValue = '';
  bool courierReadyValue = false;
  final List<double> deliveryCosts = [];
  @override
  Map<String, String> get courierData => courierDataValue;
  @override
  String get courierAddress => courierAddressValue;
  @override
  bool get courierReady => courierReadyValue;
  @override
  void setCourierData(Map<String, String> data) {
    courierDataValue = data;
  }

  @override
  void setCourierAddress(String address) {
    courierAddressValue = address;
  }

  @override
  void setCourierReady({required bool ready}) {
    courierReadyValue = ready;
  }

  @override
  void setDeliveryCost(double cost) {
    deliveryCosts.add(cost);
    deliveryCostValue = cost;
  }

  @override
  void setBonusAmount(double amount) {
    bonusAmounts.add(amount);
    super.setBonusAmount(amount);
  }

  @override
  void updateCartTotal(double cartTotal) {
    cartTotals.add(cartTotal);
  }
}

/// Фейк MenuProvider (SupportScreen: close).
class FakeMenu extends MenuProvider {
  @override
  void close() {}
}

/// Фейк BannerProvider (баннеры/loading без сети).
class FakeBanner extends BannerProvider {
  FakeBanner({this.items = const [], this.loading = false});
  final List<BannerItem> items;
  final bool loading;
  @override
  List<BannerItem> get banners => items;
  @override
  bool get isLoading => loading;
  @override
  Future<void> loadBanners({bool forceRefresh = false}) async {}
  @override
  Future<void> refresh() async {}
}

/// Фейк HomeRecommendationProvider (products/loading без сети).
class FakeHomeRec extends HomeRecommendationProvider {
  FakeHomeRec({this.items = const [], this.loading = false});
  final List<Product> items;
  final bool loading;
  @override
  List<Product> get products => items;
  @override
  bool get isLoading => loading;
  @override
  Future<void> loadRecommendations() async {}
  @override
  Future<void> refresh() async {}
}

/// Фейк GeolocationClient для widget-тестов (без платформы).
class FakeGeolocationClient implements GeolocationClient {
  FakeGeolocationClient({
    this.serviceEnabled = false,
    this.permission = LocationPermission.denied,
    this.stream = const Stream<Position>.empty(),
  });
  final bool serviceEnabled;
  final LocationPermission permission;
  final Stream<Position> stream;

  @override
  Future<bool> isServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async => permission;

  @override
  Stream<Position> getPositionStream({required LocationAccuracy accuracy}) =>
      stream;
}
