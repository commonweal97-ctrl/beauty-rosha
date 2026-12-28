// lib/widgets/product/product_price_block.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/widgets/product/info_note_sheet.dart';
import 'package:beauty_rosha/widgets/product/price_detail_sheet.dart';
import 'package:beauty_rosha/widgets/product/product_features_chips.dart';
import 'package:beauty_rosha/widgets/sale_countdown_timer.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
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
              if (product.inStock && product.stock <= 3)
                Row(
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
              else if (product.inStock)
                RichText(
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

          // Бейдж «Оригинал» + AI-фичи — в одну строку (SSOT: info-попап)
          if (product.isOriginal || product.features.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (product.isOriginal)
                  GestureDetector(
                    onTap: () {
                      final notes = product.infoNotes;
                      showInfoNoteSheet(
                        context,
                        title: notes?.originalTitle ?? 'Оригинальный товар',
                        text: notes?.originalDesc ?? '',
                        imageUrl: notes?.originalImage,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F2FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified,
                            size: 14,
                            color: Color(0xFF2F80ED),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Оригинал',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2F80ED),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (product.features.isNotEmpty)
                  ProductFeaturesChips(
                    features: product.features,
                    onTap: (f) {
                      final notes = product.infoNotes;
                      showInfoNoteSheet(
                        context,
                        title: f.text,
                        text:
                            (f.description != null &&
                                f.description!.trim().isNotEmpty)
                            ? f.description!.trim()
                            : (notes?.featureNote ?? ''),
                        imageUrl: notes?.featureImage,
                      );
                    },
                  ),
              ],
            ),
          ],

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
    final display = product.priceDisplay;
    if (display == null) {
      return const SizedBox.shrink();
    }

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

    final effectiveCardPrice = display.primaryPrice;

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
