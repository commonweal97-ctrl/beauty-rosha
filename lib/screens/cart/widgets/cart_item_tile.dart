// lib/screens/cart/widgets/cart_item_tile.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/product_price_display.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/cart/widgets/cart_item_price.dart';
import 'package:beauty_rosha/screens/cart/widgets/cart_qty_button.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/services/wishlist_service.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const _logTag = 'CartScreen';

/// Строка товара в корзине со свайп-действиями и выбором.
class CartItemTile extends StatelessWidget {
  /// Создаёт строку товара.
  const CartItemTile({
    required this.item,
    required this.cart,
    required this.swipeOffset,
    required this.isRemoving,
    required this.onSwipeDelta,
    required this.onSwipeEnd,
    required this.onCardTap,
    required this.onRemoveTap,
    super.key,
  });

  /// Данные товара из корзины.
  final Map<String, dynamic> item;

  /// Корзина.
  final CartProvider cart;

  /// Текущее смещение свайпа.
  final double swipeOffset;

  /// Анимация удаления запущена.
  final bool isRemoving;

  /// Изменение свайпа (дельта по X).
  final ValueChanged<double> onSwipeDelta;

  /// Завершение свайпа.
  final VoidCallback onSwipeEnd;

  /// Тап по карточке товара.
  final VoidCallback onCardTap;

  /// Тап «Удалить» в свайп-панели.
  final VoidCallback onRemoveTap;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final pid = item['product_id'] as int;
    final qty = asInt(item['quantity']) ?? 0;
    final name = asString(item['name']) ?? '';
    final brand = asString(item['brand']) ?? '';
    final price = asDouble(item['price']) ?? 0;
    final salePrice = asDouble(item['sale_price']);
    final imageRaw =
        asString(item['main_image_detail']) ??
        asString(item['main_image_card']) ??
        asString(item['main_image']) ??
        '';
    final image = imageRaw.replaceAll('main.webp', 'main_detail.webp');
    final stock = asInt(item['stock']) ?? 0;
    final isUnavailable = (asBool(item['unavailable']) ?? false) || stock <= 0;
    final isChecked = cart.isItemChecked(pid);
    final freeQty =
        asInt(item['free_qty']) ?? asInt(cart.freeItemsMap[pid]) ?? 0;
    final paidQty = asInt(item['paid_qty']) ?? (qty - freeQty).clamp(0, qty);
    final isAllFree = freeQty >= qty;
    final currency = context.read<CurrencyProvider>();
    final attributes = _getAttributes(item);

    final priceDisplayJson = item['price_display'];
    final priceDisplay = priceDisplayJson is Map<String, dynamic>
        ? ProductPriceDisplay.fromJson(priceDisplayJson)
        : ProductPriceDisplay.fallback(
            price: price,
            salePrice: salePrice,
            cardPrice: asDouble(item['card_price']),
            hasCard: cart.hasCard,
          );
    final displayPrice = priceDisplay.primaryPrice;
    final oldPrice = priceDisplay.secondaryPrice;
    final oldPriceStrikethrough = priceDisplay.strikethroughSecondary;

    void toggleWishlist() {
      HapticService.light();
      if (!auth.isLoggedIn) {
        MainShell.push<void>(context, const LoginScreen());
        return;
      }
      final wishlist = context.read<WishlistProvider>();
      final inWishlist = wishlist.isInWishlist(pid);
      // SSOT: WishlistService.addBatch/removeBatch (int? — count, null — ошибка)
      unawaited(() async {
        if (inWishlist) {
          final count = await WishlistService.removeBatch([pid]);
          if (count == null) {
            AppLogger.warning(_logTag, 'wishlist remove failed');
            return;
          }
          wishlist.setInWishlist(pid, value: false);
        } else {
          final count = await WishlistService.addBatch([pid]);
          if (count == null) {
            AppLogger.warning(_logTag, 'wishlist add failed');
            return;
          }
          wishlist.setInWishlist(pid, value: true);
        }
      }());
    }

    return AnimatedOpacity(
      opacity: isRemoving ? 0.0 : 1.0,
      duration: const Duration(milliseconds: 300),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(color: context.colors.brandLight),
          child: Stack(
            children: [
              Positioned.fill(
                child: Row(
                  children: [
                    const Expanded(child: SizedBox()),
                    GestureDetector(
                      onTap: toggleWishlist,
                      child: Container(
                        width: 80,
                        color: context.colors.brand,
                        alignment: Alignment.center,
                        child: Consumer<WishlistProvider>(
                          builder: (context, wishlist, _) {
                            final inWishlist = wishlist.isInWishlist(pid);
                            return Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  inWishlist
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: Colors.white,
                                  size: 22,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  inWishlist ? 'В избранном' : 'В избранное',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: onRemoveTap,
                      child: Container(
                        width: 80,
                        color: context.colors.brandDark,
                        alignment: Alignment.center,
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                              size: 22,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Удалить',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onHorizontalDragUpdate: (details) {
                  if (isRemoving) return;
                  onSwipeDelta(details.delta.dx);
                },
                onHorizontalDragEnd: (details) => onSwipeEnd(),
                child: GestureDetector(
                  onTap: onCardTap,
                  child: Transform.translate(
                    offset: Offset(swipeOffset, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        color: context.colors.surface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Stack(
                                  children: [
                                    ColorFiltered(
                                      colorFilter: isUnavailable
                                          ? const ColorFilter.matrix(<double>[
                                              0.2126,
                                              0.7152,
                                              0.0722,
                                              0,
                                              0,
                                              0.2126,
                                              0.7152,
                                              0.0722,
                                              0,
                                              0,
                                              0.2126,
                                              0.7152,
                                              0.0722,
                                              0,
                                              0,
                                              0,
                                              0,
                                              0,
                                              0.4,
                                              0,
                                            ])
                                          : const ColorFilter.mode(
                                              Colors.transparent,
                                              BlendMode.dst,
                                            ),
                                      child: ImageLoader(
                                        imageUrl: image,
                                        width: 96,
                                        height: 128,
                                      ),
                                    ),
                                    if (!isUnavailable)
                                      Positioned(
                                        top: 6,
                                        left: 6,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.85,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          padding: const EdgeInsets.all(3),
                                          child: SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: Checkbox(
                                              value: isChecked,
                                              onChanged: (_) =>
                                                  cart.toggleItem(pid),
                                              activeColor: context.colors.brand,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              materialTapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CartItemPrice(
                                      price: price,
                                      displayPrice: displayPrice,
                                      oldPrice: oldPrice,
                                      oldPriceStrikethrough:
                                          oldPriceStrikethrough,
                                      salePrice: salePrice,
                                      isSale: priceDisplay.isSale,
                                      qty: qty,
                                      freeQty: freeQty,
                                      paidQty: paidQty,
                                      isAllFree: isAllFree,
                                      isUnavailable: isUnavailable,
                                      currency: currency,
                                    ),
                                    const SizedBox(height: 4),
                                    Text.rich(
                                      TextSpan(
                                        children: [
                                          if (brand.isNotEmpty) ...[
                                            TextSpan(
                                              text: brand,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: isUnavailable
                                                    ? context
                                                          .colors
                                                          .textDisabled
                                                    : context
                                                          .colors
                                                          .textPrimary,
                                              ),
                                            ),
                                            const TextSpan(text: ' / '),
                                          ],
                                          TextSpan(
                                            text: name,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: isUnavailable
                                                  ? context.colors.textDisabled
                                                  : context.colors.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (attributes.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        attributes.join(' · '),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isUnavailable
                                              ? context.colors.textDisabled
                                              : context.colors.textMuted,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                    if (!isUnavailable) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        decoration: BoxDecoration(
                                          color: context.colors.surfaceAlt,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                          vertical: 2,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            CartQtyButton(
                                              icon: Icons.remove,
                                              onTap: () => cart.updateQuantity(
                                                pid,
                                                qty - 1,
                                              ),
                                            ),
                                            SizedBox(
                                              width: 44,
                                              child: Text(
                                                '$qty',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            CartQtyButton(
                                              icon: Icons.add,
                                              onTap: () => cart.updateQuantity(
                                                pid,
                                                qty + 1,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

List<String> _getAttributes(Map<String, dynamic> item) {
  final attributes = <String>[];
  final attrs = item['attributes'];

  if (attrs is Map) {
    final values = attrs.values.take(5);
    for (final value in values) {
      if (value != null && value.toString().isNotEmpty) {
        attributes.add(value.toString());
      }
    }
  }

  return attributes;
}
