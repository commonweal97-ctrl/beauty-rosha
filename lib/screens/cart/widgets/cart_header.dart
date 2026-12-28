// lib/screens/cart/widgets/cart_header.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/cart/widgets/cart_city_block.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/services/wishlist_service.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const _logTag = 'CartScreen';

/// Верхняя закреплённая шапка корзины: город, выбор всех и действия.
class CartHeader extends StatelessWidget {
  /// Создаёт шапку корзины.
  const CartHeader({
    required this.cart,
    required this.city,
    required this.statusBarHeight,
    required this.onOpenCityPicker,
    required this.onShareCart,
    required this.onRemoveSelected,
    super.key,
  });

  /// Корзина.
  final CartProvider cart;

  /// Название города.
  final String city;

  /// Высота статус-бара.
  final double statusBarHeight;

  /// Открыть выбор города.
  final VoidCallback onOpenCityPicker;

  /// Поделиться корзиной.
  final VoidCallback onShareCart;

  /// Удалить выбранные товары.
  final VoidCallback onRemoveSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(0, statusBarHeight + 12, 0, 12),
      child: Column(
        children: [
          CartCityBlock(city: city, onOpenCityPicker: onOpenCityPicker),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => cart.toggleAll(selectAll: !cart.allChecked),
                  child: Container(
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: Checkbox(
                            value: cart.allChecked,
                            onChanged: (v) =>
                                cart.toggleAll(selectAll: v ?? false),
                            activeColor: context.colors.brand,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Все',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                _buildIconButton(
                  context,
                  icon: Icons.favorite_border,
                  onTap: () {
                    if (cart.checkedIds.isEmpty) return;
                    final auth = context.read<AuthProvider>();
                    if (!auth.isLoggedIn) {
                      MainShell.push<void>(context, const LoginScreen());
                      return;
                    }
                    final ids = cart.checkedIds.toList();
                    final wishlist = context.read<WishlistProvider>();
                    // SSOT: WishlistService.addBatch
                    // (int? — count, null — ошибка)
                    unawaited(() async {
                      final count = await WishlistService.addBatch(ids);
                      if (count == null) {
                        AppLogger.warning(_logTag, 'wishlist add-batch failed');
                        return;
                      }
                      for (final id in ids) {
                        wishlist.setInWishlist(id, value: true);
                      }
                    }());
                  },
                ),
                const SizedBox(width: 4),
                _buildShareButton(context, onTap: onShareCart),
                const SizedBox(width: 4),
                _buildIconButton(
                  context,
                  icon: Icons.delete_outline,
                  onTap: onRemoveSelected,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton(
    BuildContext context, {
    required IconData icon,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(19)),
      child: Icon(icon, size: 22, color: context.colors.textSecondary),
    ),
  );

  Widget _buildShareButton(
    BuildContext context, {
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(19)),
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: SvgPicture.asset(
          'assets/icons/share.svg',
          width: 20,
          height: 20,
          colorFilter: ColorFilter.mode(
            context.colors.textSecondary,
            BlendMode.srcIn,
          ),
        ),
      ),
    ),
  );
}
