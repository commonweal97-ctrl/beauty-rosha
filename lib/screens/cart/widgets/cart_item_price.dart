import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Ценовой блок товара в корзине (4 ветки: нет в наличии / всё бесплатно /
/// часть бесплатно / обычная цена).
class CartItemPrice extends StatelessWidget {
  /// Создаёт ценовой блок.
  const CartItemPrice({
    required this.price,
    required this.displayPrice,
    required this.oldPrice,
    required this.oldPriceStrikethrough,
    required this.salePrice,
    required this.isSale,
    required this.qty,
    required this.freeQty,
    required this.paidQty,
    required this.isAllFree,
    required this.isUnavailable,
    required this.currency,
    super.key,
  });

  /// Обычная цена (RUB).
  final double price;

  /// Отображаемая цена (RUB, с учётом скидки/карты).
  final double displayPrice;

  /// Старая цена (RUB), если есть.
  final double? oldPrice;

  /// Зачёркивать старую цену.
  final bool oldPriceStrikethrough;

  /// Цена со скидкой (RUB), если есть.
  final double? salePrice;

  /// Признак акционной цены (SSOT `price_display.primary_kind == 'sale'`).
  final bool isSale;

  /// Количество.
  final int qty;

  /// Бесплатных штук.
  final int freeQty;

  /// Оплаченных штук.
  final int paidQty;

  /// Всё бесплатно.
  final bool isAllFree;

  /// Нет в наличии.
  final bool isUnavailable;

  /// Валюта пользователя.
  final CurrencyProvider currency;

  bool get _hasSale => isSale;

  @override
  Widget build(BuildContext context) {
    if (isUnavailable) {
      return Text(
        'Нет в наличии',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: context.colors.textMuted,
        ),
      );
    }

    if (isAllFree) {
      return Row(
        children: [
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '0 ',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: context.colors.success,
                  ),
                ),
                TextSpan(
                  text: currency.symbol,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: context.colors.success,
                    fontFamily: currency.fontFamily,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: context.formatPrice(
              price * qty,
              color: context.colors.textMuted,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ],
      );
    }

    final priceRow = Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (_hasSale)
          Text(
            '%',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: context.colors.error,
            ),
          )
        else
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
          displayPrice * (freeQty > 0 && paidQty > 0 ? paidQty : qty),
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: _hasSale ? context.colors.error : context.colors.brand,
        ),
        if (oldPrice != null)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: context.formatPrice(
              oldPrice! * qty,
              color: context.colors.textMuted,
              decoration: oldPriceStrikethrough
                  ? TextDecoration.lineThrough
                  : null,
            ),
          ),
      ],
    );

    if (freeQty > 0 && paidQty > 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          priceRow,
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '+$freeQty шт. бесплатно',
              style: TextStyle(fontSize: 11, color: context.colors.success),
            ),
          ),
        ],
      );
    }

    return priceRow;
  }
}
