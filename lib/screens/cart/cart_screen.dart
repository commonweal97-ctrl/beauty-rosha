import 'dart:async';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/plural.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/cart/widgets/cart_empty_view.dart';
import 'package:beauty_rosha/screens/cart/widgets/cart_header.dart';
import 'package:beauty_rosha/screens/cart/widgets/cart_item_tile.dart';
import 'package:beauty_rosha/screens/checkout/checkout_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/services/analytics_service.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/widgets/cart/card_banner.dart';
import 'package:beauty_rosha/widgets/cart/first_order_discount_banner.dart';
import 'package:beauty_rosha/widgets/city_picker.dart';
import 'package:beauty_rosha/widgets/common/gradient_button.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

/// Экран корзины (товары, промо, итог).
class CartScreen extends StatefulWidget {
  /// Создаёт экран.
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final Map<int, double> _swipeOffsets = {};
  final Set<int> _removingItems = {};

  final ScrollController _mainScrollController = ScrollController();
  late CartProvider _cart;

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreen('cart');
    _cart = context.read<CartProvider>();
    _cart.addListener(_onCartChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      /// 🔥 ШАГ 4: если корзина загружена только частично (`loadCartCount`),
      /// догружаем promotions и loyalty/status при первом открытии вкладки.
      final cartProvider = context.read<CartProvider>();
      if (!cartProvider.isFullyLoaded && cartProvider.items.isNotEmpty) {
        cartProvider.loadFullCart();
      }

      context.read<CityProvider>().loadDeliveryInfo();
    });
  }

  @override
  void dispose() {
    _cart.removeListener(_onCartChanged);
    _mainScrollController.dispose();
    super.dispose();
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  Widget _buildPriceWidget(
    double price, {
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    TextDecoration? decoration,
  }) {
    return context.formatPrice(
      price,
      fontSize: fontSize ?? 14,
      fontWeight: fontWeight ?? FontWeight.w600,
      color: color,
      decoration: decoration,
    );
  }

  String _formatPricePlain(double price) {
    return context.formatPricePlain(price);
  }

  String _formatShareItems(
    List<Map<String, dynamic>> items,
    CurrencyProvider currency,
  ) {
    return items
        .map((i) {
          final name = i['name'] ?? '';
          final price = _formatPricePlain(
            asDouble(i['card_price']) ?? asDouble(i['price']) ?? 0,
          );
          return '$name — $price ${currency.symbol}';
        })
        .join('\n');
  }

  String _pluralRemoveItems(int n) {
    final m10 = n % 10;
    final m100 = n % 100;
    if (m10 == 1 && m100 != 11) return '$n товар будет удалён';
    if (m10 >= 2 && m10 <= 4 && (m100 < 10 || m100 >= 20)) {
      return '$n товара будет удалено';
    }
    return '$n товаров будет удалено';
  }

  void _shareCart() {
    final box = context.findRenderObject() as RenderBox?;
    final rect = box != null ? box.localToGlobal(Offset.zero) & box.size : null;
    final cart = context.read<CartProvider>();
    final items = cart.details.values.toList();
    final selectedItems = items
        .where((i) => cart.isItemChecked(asInt(i['product_id']) ?? 0))
        .toList();
    final currency = context.read<CurrencyProvider>();
    final text = selectedItems.isNotEmpty
        ? 'Моя корзина в Б•Роща:\n${_formatShareItems(selectedItems, currency)}'
        : 'Моя корзина в Б•Роща — ${ApiConfig.baseUrl}/cart';
    SharePlus.instance.share(
      ShareParams(text: text, sharePositionOrigin: rect),
    );
  }

  Future<void> _removeSelected() async {
    final cart = context.read<CartProvider>();
    if (cart.checkedIds.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Удалить выбранные?'),
        content: Text(_pluralRemoveItems(cart.checkedIds.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Отмена',
              style: TextStyle(color: context.colors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Удалить',
              style: TextStyle(
                color: context.colors.brand,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirm ?? false) {
      final toRemove = cart.checkedIds.toList();
      await cart.removeMultiple(toRemove);
    }
  }

  void _closeAllSwipes() {
    for (final key in _swipeOffsets.keys.toList()) {
      _swipeOffsets[key] = 0;
    }
    setState(() {});
  }

  void _proceedToCheckout(CartProvider cart) {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      MainShell.push<void>(context, const LoginScreen());
      return;
    }
    // Черновик создаёт CheckoutScreen (ensureDraft) — единая точка initiate.
    MainShell.push<void>(
      context,
      CheckoutScreen(productIds: cart.checkedIds.toList()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    if (!cart.loaded) {
      return Center(
        child: CircularProgressIndicator(color: context.colors.brand),
      );
    }
    if (cart.items.isEmpty) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        ),
        child: Material(
          color: context.colors.background,
          child: CartEmptyView(
            statusBarHeight: statusBarHeight,
            onOpenCityPicker: _openCityPicker,
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      ),
      child: Material(
        color: context.colors.background,
        child: _buildCartContent(cart, statusBarHeight, bottomPadding),
      ),
    );
  }

  void _openCityPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) => CityPicker(onSelect: (city, country) {}),
    );
  }

  Widget _buildCartContent(
    CartProvider cart,
    double statusBarHeight,
    double bottomPadding,
  ) {
    final items = cart.details.entries.map((e) => e.value).toList();
    final city = context.watch<CityProvider>().city;

    const headerHeight = 185.0;

    return Stack(
      children: [
        Column(
          children: [
            SizedBox(height: statusBarHeight + headerHeight),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  final cart = context.read<CartProvider>();
                  ApiService.invalidateCache(prefix: '/api/cart/');
                  ApiService.invalidateCache(prefix: '/api/promotions/');
                  await cart.loadFullCart();
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  controller: _mainScrollController,
                  padding: const EdgeInsets.only(top: 52, bottom: 210),
                  child: Column(
                    children: [
                      // Баннер Б-карты (может вернуть SizedBox.shrink)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: CardBanner(),
                      ),
                      const SizedBox(height: 8),
                      ...items.asMap().entries.map((entry) {
                        final index = entry.key;
                        final item = entry.value;
                        final pid = asInt(item['product_id']) ?? 0;
                        final isLast = index == items.length - 1;
                        return Column(
                          key: ValueKey('cart_item_$pid'),
                          children: [
                            _buildCartItem(item, cart),
                            if (!isLast)
                              Divider(
                                height: 1,
                                thickness: 1,
                                indent: 16,
                                endIndent: 16,
                                color: context.colors.border,
                              ),
                          ],
                        );
                      }),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: CartHeader(
            cart: cart,
            city: city,
            statusBarHeight: statusBarHeight,
            onOpenCityPicker: _openCityPicker,
            onShareCart: _shareCart,
            onRemoveSelected: _removeSelected,
          ),
        ),
        Positioned(
          bottom: bottomPadding > 0 ? bottomPadding + 5 : 16,
          left: 24,
          right: 24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8, right: 4),
                  child: ScrollToTopButton(
                    scrollController: _mainScrollController,
                    threshold: 300,
                    size: 40,
                    backgroundColor: context.colors.brand.withValues(
                      alpha: 0.9,
                    ),
                    iconColor: Colors.white,
                    appearDelay: const Duration(milliseconds: 200),
                    animationDuration: const Duration(milliseconds: 200),
                  ),
                ),
              ),
              const FirstOrderDiscountBanner(),
              const SizedBox(height: 8),
              _buildCheckoutButtonContent(cart),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCheckoutButtonContent(CartProvider cart) {
    final checkedCount = cart.checkedIds.fold(
      0,
      (sum, id) => sum + (cart.items[id] ?? 0),
    );

    return GradientButton(
      text: 'К оформлению $checkedCount ${itemsWord(checkedCount)}',
      onPressed: cart.checkedIds.isNotEmpty
          ? () {
              HapticService.heavy();
              _proceedToCheckout(cart);
            }
          : null,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      trailing: _buildPriceWidget(
        cart.finalTotal,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    );
  }

  Widget _buildCartItem(Map<String, dynamic> item, CartProvider cart) {
    final pid = item['product_id'] as int;
    final isRemoving = _removingItems.contains(pid);
    return CartItemTile(
      item: item,
      cart: cart,
      swipeOffset: _swipeOffsets[pid] ?? 0,
      isRemoving: isRemoving,
      onSwipeDelta: (dx) {
        if (isRemoving) return;
        final o = _swipeOffsets[pid] ?? 0;
        var no = o + dx;
        if (no > 0) no = 0;
        if (no < -160) no = -160;
        setState(() => _swipeOffsets[pid] = no);
      },
      onSwipeEnd: () {
        final o = _swipeOffsets[pid] ?? 0;
        setState(() => _swipeOffsets[pid] = o < -80 ? -160 : 0);
      },
      onCardTap: () {
        if ((_swipeOffsets[pid] ?? 0) < -40) {
          setState(() => _swipeOffsets[pid] = 0);
          return;
        }
        MainShell.push<void>(
          context,
          ProductDetailScreen(slug: item['slug'] as String? ?? ''),
        );
      },
      onRemoveTap: () {
        HapticService.medium();
        setState(() => _removingItems.add(pid));
        _closeAllSwipes();
        Future<void>.delayed(const Duration(milliseconds: 300), () {
          cart.removeItem(pid);
          if (mounted) setState(() => _removingItems.remove(pid));
        });
      },
    );
  }
}
