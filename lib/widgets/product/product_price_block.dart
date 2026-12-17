// lib/widgets/product/product_price_block.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/core/product_price_display.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/widgets/product/price_detail_sheet.dart';
import 'package:beauty_rosha/widgets/sale_countdown_timer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

/// Блок цены товара (sale/card/regular).
class ProductPriceBlock extends StatelessWidget {
  /// Создаёт [ProductPriceBlock].
  const ProductPriceBlock({required this.product, super.key});

  /// Товар (детали).
  final ProductDetail product;

  @override
  Widget build(BuildContext context) {
    final hasActiveCard = context.watch<CartProvider>().hasCard;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 20),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (product.inStock)
                _buildPrice(hasActiveCard, context)
              else
                Text(
                  'Нет в наличии',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: context.colors.error,
                  ),
                ),
              const Spacer(),
              if (product.inStock)
                // ignore: см. обоснование ниже (осознанно)
                // ignore: prefer_if_elements_to_conditional_expressions
                // ignore: prefer_if_elements_to_conditional_expressions (читаемее)
                product.stock <= 3
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(
                            'assets/icons/lightning.svg',
                            width: 14,
                            height: 14,
                          ),
                          const SizedBox(width: 4),
                          RichText(
                            text: TextSpan(
                              text: 'Осталось ',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: context.colors.error,
                              ),
                              children: [
                                TextSpan(
                                  text: '${product.stock} шт',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : RichText(
                        text: TextSpan(
                          text: 'Осталось ',
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textMuted,
                          ),
                          children: [
                            TextSpan(
                              text: '${product.stock} шт',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: context.colors.error,
                              ),
                            ),
                          ],
                        ),
                      ),
            ],
          ),

          // Таймер обратного отсчёта акции
          if (product.hasActiveSaleDate) ...[
            const SizedBox(height: 10),
            SaleCountdownTimer(
              saleEndDate: product.saleEndDate!,
              saleStartDate: product.saleDateFrom,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrice(bool hasActiveCard, BuildContext context) {
    final display = ProductPriceDisplay.resolve(
      regularPrice: product.price,
      cardPrice: product.cardPrice,
      salePrice: product.hasSale ? product.salePrice : null,
      hasActiveCard: hasActiveCard,
    );

    if (display.isSale) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          context.formatPrice(
            display.primaryPrice,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: context.colors.error,
            prefix: '% ',
          ),
          const SizedBox(width: 6),
          if (display.secondaryPrice != null)
            context.formatPrice(
              display.secondaryPrice!,
              fontSize: 16,
              color: context.colors.textMuted,
              decoration: TextDecoration.lineThrough,
            ),
        ],
      );
    }

    final double effectiveCardPrice;
    if (hasActiveCard) {
      effectiveCardPrice = product.cardPrice ?? product.price;
    } else {
      effectiveCardPrice = product.price;
    }

    return GestureDetector(
      onTap: () {
        PriceDetailSheet.show(
          context,
          cardPrice: effectiveCardPrice,
          fullPrice: product.price,
          hasCard: hasActiveCard,
        );
      },
      child: Row(
        children: [
          Icon(
            Icons.credit_card_rounded,
            size: 28,
            color: context.colors.brand,
          ),
          const SizedBox(width: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              context.formatPrice(
                display.primaryPrice,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: context.colors.brand,
              ),
              if (display.secondaryPrice != null) ...[
                const SizedBox(width: 6),
                context.formatPrice(
                  display.secondaryPrice!,
                  fontSize: 16,
                  color: context.colors.textMuted,
                  decoration: display.strikethroughSecondary
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
