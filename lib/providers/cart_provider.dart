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
    _loadLocalCartSync();
  }

  static const _logTag = 'CartProvider';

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

  static const String _localCartKey = 'guest_cart_items';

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
        _syncGuestCartOnLogin();
      }
    });
  }

  Future<void> _syncGuestCartOnLogin() async {
    await _loadLocalCart();
    await CartLoginSync.syncOnLogin(
      items: _items,
      syncFn: CartService.syncCart,
      loadFullFn: loadFullCart,
      clearLocalFn: () => CartLocalStorage.clear(_localCartKey),
    );
  }

  void _loadLocalCartSync() {
    SharedPreferences.getInstance().then((prefs) {
      if (_disposed) return;
      try {
        final cartData = CartLocalStorage.parse(prefs.getString(_localCartKey));
        final applied = CartLocalStorage.applyParsed(cartData);
        if (applied != null) {
          _items.addAll(applied.items);
          _details.addAll(applied.details);
          _totalCount = applied.totalCount;
        }
      } on Exception catch (e) {
        AppLogger.warning(_logTag, 'loadLocalCartSync parse failed', e);
      }
      _loaded = true;
      _resolveCheckedIds();
      if (!_disposed) notifyListeners();
    });
  }

  /// Пересчитать отметки после загрузки/синхронизации:
  /// до первого выбора — все доступные, после явного выбора — только выбранные
  /// и всё ещё доступные (без самопроизвольного выбора всех товаров).
  void _resolveCheckedIds() {
    _checkedIds = CartCheckedIds.resolve(
      details: _details,
      previousChecked: _checkedIds,
      selectionTouched: _selectionTouched,
    );
  }

  int _itemsCount() => _items.values.fold(0, (sum, qty) => sum + qty);

  /// Сбросить только суммы выбранного (чекбоксы), не трогая корзину/бейдж.
  void _resetSelectionTotals() {
    _totalPrice = 0;
    _totalOldPrice = 0;
    _cardDiscount = 0;
    _saleDiscount = 0;
    _potentialCardDiscount = 0;
    _promoDiscount = 0;
    _firstOrderDiscount = 0;
    _firstOrderInfo = null;
    _finalTotal = 0;
    _freeItemsMap.clear();
    _promoProducts = [];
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
  Future<void> loadCartCount() async {
    // Гонка при старте: main_shell запускает loadCookies/checkAuth/loadCartCount
    // параллельно (Future.wait), и POST /api/cart/items уходил БЕЗ cookie → 401.
    // loadCookies идемпотентен (_cookiesLoadingFuture ??=),
    // повторно не читает prefs.
    await ApiService.loadCookies();
    await _loadLocalCart();

    final cartResult = await CartService.getItems();

    if (cartResult.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadCartCount failed: ${cartResult.errorOrNull?.message}',
      );
      // Fallback: локальные данные
      _totalCount = _items.values.fold(0, (sum, qty) => sum + qty);
      _loaded = true;
      _resolveCheckedIds();
      if (!_disposed) notifyListeners();
      return;
    }

    final data = cartResult.valueOrNull?['data'];
    if (data is! Map) {
      _loaded = true;
      _resolveCheckedIds();
      if (!_disposed) notifyListeners();
      return;
    }

    final isAuthenticated = (data['is_authenticated'] as bool?) ?? false;
    final serverItems = (data['items'] as List<dynamic>?) ?? <dynamic>[];

    if (isAuthenticated && serverItems.isNotEmpty) {
      _items.clear();
      _details.clear();

      for (final item in serverItems) {
        if (item is! Map) continue;
        final pid = item['product_id'] as int;
        final qty = item['quantity'] as int;
        _items[pid] = qty;
        _details[pid] = Map<String, dynamic>.from(item);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localCartKey);
    } else if (serverItems.isNotEmpty) {
      for (final item in serverItems) {
        if (item is! Map) continue;
        final pid = item['product_id'] as int;
        final localQty = _items[pid] ?? 1;

        _items[pid] = localQty;
        final merged = Map<String, dynamic>.from(item);
        merged['quantity'] = localQty;
        _details[pid] = merged;
      }
    } else if (_items.isNotEmpty && isAuthenticated) {
      final syncItems = _items.entries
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

    _totalCount = _items.values.fold(0, (sum, qty) => sum + qty);
    _loaded = true;
    _resolveCheckedIds();
    await _saveToCache();

    if (!_disposed) notifyListeners();
  }

  /// 🔥 ШАГ 4: тяжёлая загрузка — `/api/cart/items` + promotions
  /// + loyalty/status. Вызывается из `CartScreen` и при `reload`.
  /// Загрузить полную корзину (items/details).
  Future<void> loadFullCart() async {
    await _loadLocalCart();

    final cartResult = await CartService.getItems();

    if (cartResult.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadFullCart failed: ${cartResult.errorOrNull?.message}',
      );
      // Fallback: оставляем локальные данные
      _resolveCheckedIds();
      if (_items.isNotEmpty) {
        if (_checkedIds.isNotEmpty) {
          await _loadPromotions(_checkedIds.toList());
        } else {
          _promoRequestSeq++;
          _resetSelectionTotals();
        }
        await _loadCardStatus();
      }
      _totalCount = _items.values.fold(0, (sum, qty) => sum + qty);
      _loaded = true;
      _fullyLoaded = true;
      await _saveToCache();
      notifyListeners();
      return;
    }

    final data = cartResult.valueOrNull?['data'];
    if (data is! Map) {
      _resolveCheckedIds();
      _loaded = true;
      _fullyLoaded = true;
      notifyListeners();
      return;
    }

    final isAuthenticated = (data['is_authenticated'] as bool?) ?? false;
    final serverItems = (data['items'] as List<dynamic>?) ?? <dynamic>[];

    if (isAuthenticated && serverItems.isNotEmpty) {
      _items.clear();
      _details.clear();

      for (final item in serverItems) {
        if (item is! Map) continue;
        final pid = item['product_id'] as int;
        final qty = item['quantity'] as int;
        _items[pid] = qty;
        _details[pid] = Map<String, dynamic>.from(item);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localCartKey);
    } else if (serverItems.isNotEmpty) {
      for (final item in serverItems) {
        if (item is! Map) continue;
        final pid = item['product_id'] as int;
        final localQty = _items[pid] ?? 1;

        _items[pid] = localQty;
        final merged = Map<String, dynamic>.from(item);
        merged['quantity'] = localQty;
        _details[pid] = merged;
      }
    } else if (_items.isNotEmpty && isAuthenticated) {
      // Защита от рекурсии: сервер пуст, локально есть — синхронизируем 1 раз.
      final syncItems = _items.entries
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

    _totalCount = _items.values.fold(0, (sum, qty) => sum + qty);
    _loaded = true;
    _fullyLoaded = true;
    _resolveCheckedIds();
    await _saveToCache();

    if (_items.isNotEmpty) {
      await PromotionService.fetchActivePromotions();
      if (_checkedIds.isNotEmpty) {
        await _loadPromotions(_checkedIds.toList());
      } else {
        _promoRequestSeq++;
        _resetSelectionTotals();
      }
    }

    await _loadCardStatus();

    notifyListeners();
  }

  Future<void> _loadCardStatus() async {
    final status = await CartCardStatus.load();
    if (status == null) return;
    _cardStatus = status;
    if (!_disposed) notifyListeners();
  }

  /// Синхронизировать корзину с сервером.
  Future<void> syncFromServer() async {
    if (_items.isEmpty) return;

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

    _items.clear();
    _details.clear();

    for (final item in serverItems) {
      if (item is! Map) continue;
      final pid = item['product_id'] as int;
      final qty = item['quantity'] as int;
      _items[pid] = qty;
      _details[pid] = Map<String, dynamic>.from(item);
    }

    _resolveCheckedIds();

    _totalCount = _items.values.fold(0, (sum, qty) => sum + qty);
    await _saveToCache();

    if (_items.isNotEmpty && _checkedIds.isNotEmpty) {
      await _loadPromotions(_checkedIds.toList());
    } else if (_checkedIds.isEmpty) {
      _promoRequestSeq++;
      _resetSelectionTotals();
    }

    await _loadCardStatus();

    if (!_disposed) notifyListeners();
  }

  Future<void> _saveLocalCart() async {
    await CartLocalStorage.save(_localCartKey, _items, _details);
  }

  Future<void> _loadLocalCart() async {
    final data = await CartLocalStorage.load(_localCartKey);
    if (data == null) return;
    for (final item in data) {
      final pid = item['product_id'] as int?;
      final qty = item['quantity'] as int?;
      if (pid == null || qty == null) continue;
      _items[pid] = qty;
      _details[pid] = item;
    }
  }

  Future<void> _saveToCache() async {
    final count = _items.values.fold(0, (sum, qty) => sum + qty);
    await CartLocalStorage.saveCount('cached_cart_count', count);
    await _saveLocalCart();
  }

  /// Сбросить корзину (logout).
  void reset() {
    _promoRequestSeq++;
    _items.clear();
    _details.clear();
    _checkedIds.clear();
    _selectionTouched = false;
    _loaded = false;
    _fullyLoaded = false;
    _totalPrice = 0;
    _totalOldPrice = 0;
    _saleDiscount = 0;
    _potentialCardDiscount = 0;
    _cardDiscount = 0;
    _promoDiscount = 0;
    _firstOrderDiscount = 0;
    _firstOrderInfo = null;
    _finalTotal = 0;
    _totalCount = 0;
    _hasCard = false;
    _cardStatus = null;
    _freeItemsMap.clear();
    _promoProducts.clear();
    _saveToCache();
    notifyListeners();
  }

  void _updateCardState(bool newHasCard, double newCardDiscount) {
    _hasCard = newHasCard;
    _cardDiscount = newCardDiscount;
  }

  Future<void> _loadPromotions([List<int>? productIds]) async {
    final ids = productIds ?? _items.keys.toList();
    if (ids.isEmpty) return;

    final seq = ++_promoRequestSeq;
    final quantities = <String, int>{};
    for (final id in ids) {
      quantities[id.toString()] = _items[id] ?? 1;
    }

    final promoData = await CartPromotions.load(ids, quantities);
    if (_disposed || seq != _promoRequestSeq) return;
    if (promoData == null) return;

    final pricesRaw = promoData['prices'];
    final applied = CartPromotions.apply(promoData);
    _totalPrice = applied['totalPrice'] as double;
    _totalOldPrice = applied['totalOldPrice'] as double;
    _saleDiscount = applied['saleDiscount'] as double;
    _potentialCardDiscount = applied['potentialCardDiscount'] as double;
    _promoDiscount = applied['promoDiscount'] as double;
    _firstOrderDiscount = applied['firstOrderDiscount'] as double;
    _firstOrderInfo = applied['firstOrderInfo'] as Map<String, dynamic>?;
    _finalTotal = applied['finalTotal'] as double;
    _totalCount = _items.values.fold(0, (sum, qty) => sum + qty);
    _updateCardState(
      applied['hasCard'] as bool,
      applied['cardDiscount'] as double,
    );

    _freeItemsMap.clear();
    final freeItemsRaw = applied['freeItems'];
    if (freeItemsRaw is List) {
      for (final fi in freeItemsRaw) {
        if (fi is! Map) continue;
        final pid = fi['product_id'] as int;
        _freeItemsMap[pid] = (_freeItemsMap[pid] ?? 0) + 1;
      }
    }

    final pp = applied['promoProducts'];
    if (pp is List) {
      _promoProducts = pp
          .whereType<Map<String, dynamic>>()
          .map(Map<String, dynamic>.from)
          .toList();
    }

    if (pricesRaw is Map) {
      for (final entry in _details.entries) {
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

    if (_hasCard && _cardStatus == null) {
      await _loadCardStatus();
    }

    await _saveToCache();
    if (!_disposed) notifyListeners();
  }

  /// Добавить товар (полные данные product).
  void addItemFull(Map<String, dynamic> productData, int quantity) {
    final pid = productData['product_id'] as int;
    final stock = (productData['stock'] ?? 0) as int;
    final oldQty = _items[pid] ?? 0;
    final actualQty = (oldQty + quantity).clamp(
      0,
      stock > 0 ? stock : oldQty + quantity,
    );
    _items[pid] = actualQty;
    _details[pid] = Map<String, dynamic>.from(productData);
    _details[pid]!['quantity'] = actualQty;
    _loaded = true;

    _totalCount = _items.values.fold(0, (sum, qty) => sum + qty);

    if (!(_details[pid]?['unavailable'] == true ||
        ((_details[pid]?['stock'] as num?) ?? 0) <= 0)) {
      _checkedIds.add(pid);
    }

    recalculateLocal(_checkedIds);

    _saveToCache();
    notifyListeners();

    CrashlyticsService.log('Added to cart: product $pid, qty $quantity');

    _addToCartFn(pid, quantity: quantity).then((result) {
      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'addToCart($pid) failed: ${result.errorOrNull?.message}',
        );
        // 🔥 ОТКАТ локального изменения (товар не принят сервером)
        if (_disposed) return;
        if (oldQty > 0) {
          // Было до добавления — вернуть oldQty
          _items[pid] = oldQty;
          _details[pid]?['quantity'] = oldQty;
        } else {
          // Не было — удалить
          _items.remove(pid);
          _details.remove(pid);
          _checkedIds.remove(pid);
        }
        _totalCount = _items.values.fold(0, (sum, qty) => sum + qty);
        recalculateLocal(Set<int>.from(_checkedIds));
        _saveToCache();
        notifyListeners();
      }
    });
  }

  /// Пересчитать локально (без сервера) по отмеченным.
  void recalculateLocal(Set<int> checkedIds) {
    _checkedIds = checkedIds;

    if (checkedIds.isEmpty) {
      // Инвалидируем in-flight расчёт акций: ответ для старого выбора
      // не должен вернуть суммы после снятия всех галочек.
      _promoRequestSeq++;
      _resetSelectionTotals();
      // totalCount — бейдж корзины (все товары), не выбранные.
      _totalCount = _itemsCount();
      notifyListeners();
      return;
    }

    _loadPromotions(checkedIds.toList());
  }

  /// Обновить количество (clamp по stock).
  Future<void> updateQuantity(int productId, int newQty) async {
    final stock = (_details[productId]?['stock'] ?? 0) as int;
    final effectiveQty = stock > 0 && newQty > stock ? stock : newQty;
    if (effectiveQty <= 0) {
      _items.remove(productId);
      _details.remove(productId);
      _checkedIds.remove(productId);

      unawaited(
        CrashlyticsService.log('Removed from cart: product $productId'),
      );
    } else {
      _items[productId] = effectiveQty;
      if (_details.containsKey(productId)) {
        _details[productId]!['quantity'] = effectiveQty;
      }

      unawaited(
        CrashlyticsService.log(
          'Updated cart quantity: product $productId, qty $effectiveQty',
        ),
      );
    }
    await _saveToCache();
    notifyListeners();

    unawaited(
      _updateQuantityFn(productId, effectiveQty).then((result) {
        if (result.isFailure) {
          AppLogger.warning(
            _logTag,
            'updateQuantity($productId) failed: '
            '${result.errorOrNull?.message}',
          );
        }
      }),
    );

    if (_items.isNotEmpty && _checkedIds.isNotEmpty) {
      unawaited(_loadPromotions(_checkedIds.toList()));
    } else if (_checkedIds.isEmpty) {
      _promoRequestSeq++;
      _resetSelectionTotals();
      _totalCount = _itemsCount();
      notifyListeners();
    }
  }

  /// Удалить товар (с пересчётом).
  Future<void> removeItem(int productId) async {
    _items.remove(productId);
    _details.remove(productId);
    _checkedIds.remove(productId);
    await _saveToCache();
    notifyListeners();

    unawaited(CrashlyticsService.log('Removed from cart: product $productId'));

    unawaited(
      _removeFromCartFn(productId).then((result) {
        if (result.isFailure) {
          AppLogger.warning(
            _logTag,
            'removeFromCart($productId) failed: '
            '${result.errorOrNull?.message}',
          );
        }
      }),
    );

    if (_items.isNotEmpty) {
      if (_checkedIds.isNotEmpty) {
        unawaited(_loadPromotions(_checkedIds.toList()));
      } else {
        _promoRequestSeq++;
        _resetSelectionTotals();
        _totalCount = _itemsCount();
      }
    } else {
      _promoRequestSeq++;
      _resetSelectionTotals();
      _totalCount = 0;
      _hasCard = false;
      _checkedIds.clear();
      _selectionTouched = false;
    }
    await _saveToCache();
    notifyListeners();
  }

  /// Удалить товар без пересчёта (silent).
  Future<void> removeItemSilent(int productId) async {
    _items.remove(productId);
    _details.remove(productId);
    _checkedIds.remove(productId);
    await _saveToCache();

    AppLogger.info(_logTag, 'removeItemSilent: $productId');
    notifyListeners();

    final result = await _removeFromCartFn(productId);

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'removeItemSilent($productId) failed: '
        '${result.errorOrNull?.message}',
      );
    }
  }

  /// Удалить несколько товаров.
  Future<void> removeMultiple(List<int> productIds) async {
    if (productIds.isEmpty) return; // guard: пустой список — no-op (Bug-2 fix)
    for (final pid in productIds) {
      _items.remove(pid);
      _details.remove(pid);
      _checkedIds.remove(pid);
    }
    if (_items.isEmpty) {
      _promoRequestSeq++;
      _resetSelectionTotals();
      _totalCount = 0;
      _hasCard = false;
      _checkedIds.clear();
      _selectionTouched = false;
    } else if (_checkedIds.isNotEmpty) {
      unawaited(_loadPromotions(_checkedIds.toList()));
    } else {
      _promoRequestSeq++;
      _resetSelectionTotals();
      _totalCount = _itemsCount();
    }
    await _saveToCache();
    notifyListeners();

    final result = await _removeMultipleFn(productIds);

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'removeMultiple failed: ${result.errorOrNull?.message}',
      );
    }
  }

  /// Удалить товар (API) и обновить.
  Future<void> removeFromCart(int productId) async {
    _items.remove(productId);
    _details.remove(productId);
    _checkedIds.remove(productId);
    await _saveToCache();
    notifyListeners();

    unawaited(CrashlyticsService.log('Removed from cart: product $productId'));

    unawaited(
      _removeFromCartFn(productId).then((result) {
        if (result.isFailure) {
          AppLogger.warning(
            _logTag,
            'removeFromCart($productId) failed: '
            '${result.errorOrNull?.message}',
          );
        }
      }),
    );

    if (_items.isEmpty) {
      _promoRequestSeq++;
      _resetSelectionTotals();
      _totalCount = 0;
      _hasCard = false;
      _checkedIds.clear();
      _selectionTouched = false;
    } else if (_checkedIds.isNotEmpty) {
      unawaited(_loadPromotions(_checkedIds.toList()));
    } else {
      _promoRequestSeq++;
      _resetSelectionTotals();
      _totalCount = _itemsCount();
    }

    await _saveToCache();
    notifyListeners();
  }

  /// Добавить товар (API).
  void addItem(int productId, int quantity) {
    if (quantity <= 0) return;
    _items[productId] = (_items[productId] ?? 0) + quantity;
    _saveToCache();
    notifyListeners();
  }

  /// Добавить 1 шт (alias).
  void addToCart(int productId) {
    addItem(productId, 1);
  }

  /// Очистить корзину.
  void clearCart() {
    _promoRequestSeq++;
    _items.clear();
    _details.clear();
    _checkedIds.clear();
    _selectionTouched = false;
    _resetSelectionTotals();
    _totalCount = 0;
    _hasCard = false;
    _cardStatus = null;
    _saveToCache();
    notifyListeners();

    CrashlyticsService.log('Cart cleared');
  }
}
