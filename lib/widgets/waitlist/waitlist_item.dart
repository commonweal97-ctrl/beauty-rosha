import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/core/product_price_display.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/common/gradient_button.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:beauty_rosha/widgets/product/cross_sells_sheet.dart';
import 'package:flutter_svg/flutter_svg.dart';
// lib/widgets/waitlist/waitlist_item.dart
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Элемент листа ожидания (товар + кросс-сейлы).
class WaitlistItem extends StatelessWidget {
  /// Создаёт элемент.
  const WaitlistItem({
    required this.item,
    required this.crossSells,
    required this.onToggleSelect,
    required this.onRemove,
    required this.onShare,
    super.key,
    this.isSelected = false,
  });

  /// Данные товара.
  final Map<String, dynamic> item;

  /// Кросс-сейлы.
  final List<ProductCrossSell> crossSells;

  /// Выбран ли.
  final bool isSelected;

  /// Переключить выбор.
  final VoidCallback onToggleSelect;

  /// Удалить.
  final VoidCallback onRemove;

  /// Поделиться.
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final pid = item['id'] as int;
    final name = item['name'] as String? ?? '';
    final brand = item['brand'] as String? ?? '';
    final price = asDouble(item['price']) ?? 0;
    final salePrice = asDouble(item['sale_price']);
    final cardPrice = asDouble(item['card_price']);
    final mainImage = item['main_image'] as String?;
    final slug = item['slug'] as String? ?? '';
    final stock = item['stock'] as int? ?? 0;
    final inStock = stock > 0;
    final rating = asDouble(item['average_rating']) ?? 0;
    final reviewCount = item['review_count'] as int? ?? 0;
    final attributes = _extractAttributes();

    final auth = context.watch<AuthProvider>();
    final hasActiveCard = auth.isLoggedIn;
    final cart = context.watch<CartProvider>();
    final inCartQty = cart.getQuantity(pid);

    double displayPrice;
    double? oldPrice;
    bool oldPriceStrikethrough;

    // SSOT: price_display с сервера (правило 120); fallback — локальный расчёт.
    final pdJson = item['price_display'];
    if (pdJson is Map<String, dynamic>) {
      final pd = ProductPriceDisplay.fromJson(pdJson);
      displayPrice = pd.primaryPrice;
      oldPrice = pd.secondaryPrice;
      oldPriceStrikethrough = pd.strikethroughSecondary;
    } else if (salePrice != null && salePrice > 0 && salePrice < price) {
      displayPrice = salePrice;
      oldPrice = price;
      oldPriceStrikethrough = true;
    } else if (hasActiveCard && cardPrice != null && cardPrice < price) {
      displayPrice = cardPrice;
      oldPrice = price;
      oldPriceStrikethrough = true;
    } else if (hasActiveCard) {
      displayPrice = cardPrice ?? price;
      oldPrice = cardPrice != null && cardPrice < price ? price : null;
      oldPriceStrikethrough = oldPrice != null;
    } else {
      displayPrice = cardPrice != null && cardPrice < price ? cardPrice : price;
      oldPrice = cardPrice != null && cardPrice < price ? price : null;
      oldPriceStrikethrough = false;
    }

    void addToCart() {
      if (!inStock) return;
      if (inCartQty >= stock) return;
      HapticService.light();
      cart.addItemFull({
        'product_id': pid,
        'quantity': 1,
        'name': name,
        'slug': slug,
        'price': price,
        'sale_price': salePrice,
        'card_price': cardPrice ?? price,
        'main_image': mainImage ?? '',
        'stock': stock,
        'brand': brand,
        'category_id': null,
        'unavailable': false,
      }, 1);
      showAppleSnackBar(context, '$name добавлен в корзину');
    }

    void showActionsSheet() {
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Container(
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  onShare();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/share.svg',
                        width: 22,
                        height: 22,
                        colorFilter: ColorFilter.mode(
                          context.colors.textPrimary,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Поделиться',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: context.colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: context.colors.border),
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  onRemove();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        size: 22,
                        color: context.colors.brand,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Убрать из листа ожидания',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: context.colors.brand,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(
          bottom: BorderSide(
            color: context.colors.border.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => MainShell.push<void>(
                    context,
                    ProductDetailScreen(slug: slug),
                  ),
                  child: Stack(
                    children: [
                      ImageLoader(
                        imageUrl: mainImage,
                        width: 96,
                        height: 128,
                        borderRadius: 12,
                      ),
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Checkbox(
                            value: isSelected,
                            onChanged: (_) => onToggleSelect(),
                            activeColor: context.colors.brand,
                            checkColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (salePrice != null &&
                          salePrice > 0 &&
                          salePrice < price)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            context.formatPrice(
                              displayPrice,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: context.colors.error,
                              prefix: '% ',
                            ),
                            const SizedBox(width: 6),
                            context.formatPrice(
                              price,
                              color: context.colors.textMuted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ],
                        )
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Transform.translate(
                              offset: const Offset(0, 2),
                              child: Icon(
                                Icons.credit_card_rounded,
                                size: 22,
                                color: context.colors.brand,
                              ),
                            ),
                            const SizedBox(width: 4),
                            context.formatPrice(
                              displayPrice,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: context.colors.brand,
                            ),
                            if (oldPrice != null) ...[
                              const SizedBox(width: 6),
                              context.formatPrice(
                                oldPrice,
                                color: context.colors.textMuted,
                                decoration: oldPriceStrikethrough
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ],
                          ],
                        ),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          children: brand.isNotEmpty
                              ? [
                                  TextSpan(
                                    text: '$brand ',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                  TextSpan(
                                    text: '/ ',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                  TextSpan(
                                    text: name,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                ]
                              : [
                                  TextSpan(
                                    text: name,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: context.colors.textPrimary,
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
                            color: context.colors.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (reviewCount > 0) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              size: 14,
                              color: Color(0xFFFFCC00),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              rating.toStringAsFixed(1),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: context.colors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '• $reviewCount',
                              style: TextStyle(
                                fontSize: 11,
                                color: context.colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      if (inStock)
                        GradientButton(
                          text: inCartQty > 0
                              ? 'В корзине ($inCartQty)'
                              : 'В корзину',
                          onPressed: inCartQty < stock ? addToCart : null,
                          height: 40,
                          borderRadius: 12,
                          fontSize: 13,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.surfaceAlt,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Нет в наличии',
                            style: TextStyle(
                              color: context.colors.textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: showActionsSheet,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Icon(
                      Icons.more_vert,
                      color: context.colors.textMuted,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (crossSells.isNotEmpty) _buildCrossSellsBlock(context),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildCrossSellsBlock(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final itemWidth = (screenWidth - 24 - 12 - 5 * 6) / 6;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              useRootNavigator: true,
              builder: (ctx) => CrossSellsSheet(
                crossSells: crossSells,
                onTap: (slug) => MainShell.push<void>(
                  context,
                  ProductDetailScreen(slug: slug),
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Похожие товары',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textMuted,
                  ),
                ),
                Text(
                  'Все ›',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: itemWidth * 4 / 3,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: crossSells.length.clamp(0, 6),
            itemBuilder: (context, index) {
              final item = crossSells[index];
              return Padding(
                padding: EdgeInsets.only(right: index < 5 ? 6 : 0),
                child: GestureDetector(
                  onTap: () => MainShell.push<void>(
                    context,
                    ProductDetailScreen(slug: item.slug),
                  ),
                  child: ImageLoader(
                    imageUrl: item.mainImage,
                    width: itemWidth,
                    height: itemWidth * 4 / 3,
                    borderRadius: 8,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  List<String> _extractAttributes() {
    final attrs = <String>[];
    final attributes = item['attributes'];
    if (attributes is Map) {
      for (final value in attributes.values.take(3)) {
        if (value != null && value.toString().isNotEmpty) {
          attrs.add(value.toString());
        }
      }
    }
    return attrs;
  }
}
