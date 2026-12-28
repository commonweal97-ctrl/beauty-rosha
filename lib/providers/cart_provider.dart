// lib/providers/cart_provider.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart/cart_card_status.dart';
import 'package:beauty_rosha/providers/cart/cart_checked_ids.dart';
import 'package:beauty_rosha/providers/cart/cart_local_storage.dart';
import 'package:beauty_rosha/providers/cart/cart_login_sync.dart';
import 'package:beauty_rosha/providers/cart/cart_promotions.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/cart_service.dart';
import 'package:beauty_rosha/services/crashlytics_service.dart';
import 'package:beauty_rosha/services/promotion_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'cart/cart_provider_loading.dart';
part 'cart/cart_provider_mutations.dart';
part 'cart/cart_provider_promotions.dart';

const _logTag = 'CartProvider';
const _localCartKey = 'guest_cart_items';

/// Функция добавления в корзину (seam).
typedef CartFnAdd =
    Future<Result<Map<String, dynamic>>> Function(
      int productId, {
      int quantity,
    });

/// Функция обновления количества (seam).
typedef CartFnUpdate =
    Future<Result<Map<String, dynamic>>> Function(int productId, int quantity);

/// Функция удаления из корзины (seam).
typedef CartFnRemove =
    Future<Result<Map<String, dynamic>>> Function(int productId);

/// Функция удаления нескольких (seam).
typedef CartFnRemoveMulti =
    Future<Result<Map<String, dynamic>>> Function(List<int> ids);

/// Провайдер корзины: items/details, тоталы, promotions, гостевая/серверная.
class CartProvider extends ChangeNotifier {
  /// Создать провайдер (seam для тестов).
  CartProvider({
    CartFnAdd? addToCartFn,
    CartFnUpdate? updateQuantityFn,
    CartFnRemove? removeFromCartFn,
    CartFnRemoveMulti? removeMultipleFn,
  }) : _addToCartFn = addToCartFn ?? CartService.addToCart,
       _updateQuantityFn = updateQuantityFn ?? CartService.updateQuantity,
       _removeFromCartFn = removeFromCartFn ?? CartService.removeFromCart,
       _removeMultipleFn = removeMultipleFn ?? CartService.removeMultiple {
    _loadLocalCartSync(this);
  }

  final Map<int, int> _items = {};
  final Map<int, Map<String, dynamic>> _details = {};
  bool _loaded = false;
  bool _fullyLoaded = false;
  bool _disposed = false;
  bool _authListenerAdded = false;
  final CartFnAdd _addToCartFn;
  final CartFnUpdate _updateQuantityFn;
  final CartFnRemove _removeFromCartFn;
  final CartFnRemoveMulti _removeMultipleFn;

  double _totalPrice = 0;
  double _totalOldPrice = 0;
  double _cardDiscount = 0;
  double _saleDiscount = 0;
  double _potentialCardDiscount = 0;
  double _promoDiscount = 0;
  double _firstOrderDiscount = 0;
  Map<String, dynamic>? _firstOrderInfo;
  double _finalTotal = 0;
  int _totalCount = 0;
  bool _hasCard = false;
  String? _cardStatus;
  final Map<int, int> _freeItemsMap = {};
  List<Map<String, dynamic>> _promoProducts = [];

  Set<int> _checkedIds = {};
  // true после явного выбора пользователя (toggleItem/toggleAll):
  // reload/sync сохраняют выбор, а не сбрасывают на «все доступные».
  bool _selectionTouched = false;
  // Защита от гонки ответов /api/promotions/cart-by-ids:
  // применяем только ответ последнего запроса выбора.
  int _promoRequestSeq = 0;

  /// Товары: productId -> quantity.
  Map<int, int> get items => _items;

  /// Детали товаров (product data).
  Map<int, Map<String, dynamic>> get details => _details;

  /// Загружена (счётчик).
  bool get loaded => _loaded;

  /// 🔥 ШАГ 4: `isFullyLoaded` — true только после `loadFullCart`.
  /// `loadCartCount()` ставит `_loaded = true`, но `_fullyLoaded = false`.
  /// `CartScreen` использует это, чтобы понять, нужно ли догружать promotions.
  bool get isFullyLoaded => _fullyLoaded;

  /// Общее количество (шт) — badge.
  int get totalCount => _totalCount;

  /// Итоговая сумма (с учётом скидок/акций).
  double get finalTotal => _finalTotal;

  /// Скидка по акции/распродаже (с сервера, `sale_discount`).
  double get saleDiscount => _saleDiscount;

  /// Потенциальная скидка Б-карты (с сервера, `potential_card_discount`).
  double get potentialCardDiscount => _potentialCardDiscount;

  /// Скидка по Б-карте.
  double get cardDiscount => _cardDiscount;

  /// Скидка по акциям.
  double get promoDiscount => _promoDiscount;

  /// Скидка первого заказа.
  double get firstOrderDiscount => _firstOrderDiscount;

  /// Инфо о скидке первого заказа.
  Map<String, dynamic>? get firstOrderInfo => _firstOrderInfo;

  /// Сумма со скидками (без доставки).
  double get totalPrice => _totalPrice;

  /// Сумма без скидок (старая).
  double get totalOldPrice => _totalOldPrice;

  /// Есть Б-карта.
  bool get hasCard => _hasCard;

  /// Статус Б-карты (loyalty).
  String? get cardStatus => _cardStatus;

  /// Бесплатные товары (2+1 и т.п.).
  Map<int, int> get freeItemsMap => _freeItemsMap;

  /// Товары с акциями.
  List<Map<String, dynamic>> get promoProducts => _promoProducts;

  /// Отмеченные товары (для оформления).
  Set<int> get checkedIds => _checkedIds;

  /// Количество товара в корзине (0 — нет).
  int getQuantity(int productId) => _items[productId] ?? 0;

  /// SSOT: payload [{product_id, quantity}] для checkout/initiate (правило 100).
  /// Приоритет _items (актуален), fallback details[pid]['quantity'], иначе 1.
  List<Map<String, dynamic>> itemsPayload(List<int> ids) {
    final out = <Map<String, dynamic>>[];
    for (final pid in ids) {
      final q =
          _items[pid] ?? (_details[pid]?['quantity'] as num?)?.toInt() ?? 1;
      out.add({'product_id': pid, 'quantity': q});
    }
    return out;
  }

  /// Товар в корзине?
  bool isInCart(int productId) => _items.containsKey(productId);

  /// Товар отмечен для оформления?
  bool isItemChecked(int productId) => _checkedIds.contains(productId);

  /// Все доступные товары отмечены?
  bool get allChecked {
    final available = _details.keys
        .where(
          (id) =>
              !(_details[id]?['unavailable'] == true ||
                  ((_details[id]?['stock'] as num?) ?? 0) <= 0),
        )
        .toSet();
    return available.isNotEmpty && _checkedIds.length == available.length;
  }

  void _notify() => notifyListeners();

  /// Освободить ресурсы (listener).
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Слушать смену авторизации (гостевая корзина -> сервер).
  void listenToAuth(AuthProvider auth) {
    if (_authListenerAdded) return;
    _authListenerAdded = true;

    auth.addListener(() {
      if (!auth.isLoading && auth.isLoggedIn) {
        _syncGuestCartOnLogin(this);
      }
    });
  }

  /// Отметить/снять все доступные товары.
  void toggleAll({required bool selectAll}) {
    _selectionTouched = true;
    final available = CartCheckedIds.available(_details);
    _checkedIds = selectAll ? available : {};
    recalculateLocal(_checkedIds);
    notifyListeners();
  }

  /// Переключить отметку товара.
  void toggleItem(int productId) {
    _selectionTouched = true;
    if (_checkedIds.contains(productId)) {
      _checkedIds.remove(productId);
    } else {
      _checkedIds.add(productId);
    }
    recalculateLocal(_checkedIds);
    notifyListeners();
  }

  /// 🔥 ШАГ 4: лёгкая загрузка — только `/api/cart/items`.
  /// Нужна на старте для бейджа `totalCount` в BottomNav.
  /// НЕ тянет promotions и loyalty/status.
  /// Загрузить счётчик корзины (badge).
  Future<void> loadCartCount() => _loadCartCount(this);

  /// 🔥 ШАГ 4: тяжёлая загрузка — `/api/cart/items` + promotions
  /// + loyalty/status. Вызывается из `CartScreen` и при `reload`.
  /// Загрузить полную корзину (items/details).
  Future<void> loadFullCart() => _loadFullCart(this);

  /// Синхронизировать корзину с сервером.
  Future<void> syncFromServer() => _syncFromServer(this);

  /// Сбросить корзину (logout).
  void reset() => _reset(this);

  /// Добавить товар (полные данные product).
  void addItemFull(Map<String, dynamic> productData, int quantity) =>
      _addItemFull(this, productData, quantity);

  /// Пересчитать локально (без сервера) по отмеченным.
  void recalculateLocal(Set<int> checkedIds) =>
      _recalculateLocal(this, checkedIds);

  /// Обновить количество (clamp по stock).
  Future<void> updateQuantity(int productId, int newQty) =>
      _updateQuantity(this, productId, newQty);

  /// Удалить товар (с пересчётом).
  Future<void> removeItem(int productId) => _removeItem(this, productId);

  /// Удалить товар без пересчёта (silent).
  Future<void> removeItemSilent(int productId) =>
      _removeItemSilent(this, productId);

  /// Удалить несколько товаров.
  Future<void> removeMultiple(List<int> productIds) =>
      _removeMultiple(this, productIds);

  /// Удалить товар (API) и обновить.
  Future<void> removeFromCart(int productId) =>
      _removeFromCart(this, productId);

  /// Добавить товар (API).
  void addItem(int productId, int quantity) =>
      _addItem(this, productId, quantity);

  /// Добавить 1 шт (alias).
  void addToCart(int productId) {
    addItem(productId, 1);
  }

  /// Очистить корзину.
  void clearCart() => _clearCart(this);
}
