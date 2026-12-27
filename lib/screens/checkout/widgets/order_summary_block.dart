// lib/screens/checkout/widgets/order_summary_block.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Итоги заказа (checkout): суммы, доставка, скидки.
class OrderSummaryBlock extends StatelessWidget {
  /// Создаёт блок.
  const OrderSummaryBlock({super.key, this.selectedIds});

  /// Снапшот выбора checkout; null — fallback на live cart.checkedIds.
  final List<int>? selectedIds;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final currency = context.watch<CurrencyProvider>();
    final checkout = context.watch<CheckoutProvider>();
    final selected = selectedIds?.toSet() ?? cart.checkedIds;

    final checkedCount = selected.fold(
      0,
      (sum, id) => sum + (cart.items[id] ?? 0),
    );
    final totalOldPrice = cart.totalOldPrice;
    final cardDiscount = cart.cardDiscount;
    final promoDiscount = cart.promoDiscount;
    final firstOrderDiscount = cart.firstOrderDiscount;
    final deliveryCost = checkout.deliveryCost;
    // Деньги: серверный total (SSOT). Fallback УДАЛЁН (правило 128).
    final serverTotal = checkout.serverTotal;
    final hasCard = cart.hasCard;

    final saleDiscount = cart.saleDiscount;

    return Container(
      color: context.colors.surface,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Сводка',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          _buildRow(
            context,
            'Товары ($checkedCount шт.)',
            context.formatPrice(totalOldPrice),
            currency,
          ),

          if (hasCard && cardDiscount > 0)
            _buildRow(
              context,
              'Скидка по Б-карте',
              context.formatPrice(cardDiscount, prefix: '−'),
              currency,
              isDiscount: true,
            ),

          if (saleDiscount > 0)
            _buildRow(
              context,
              'Скидка по акции',
              context.formatPrice(saleDiscount, prefix: '−'),
              currency,
              isDiscount: true,
            ),

          if (promoDiscount > 0)
            _buildRow(
              context,
              'Промо-акция',
              context.formatPrice(promoDiscount, prefix: '−'),
              currency,
              isDiscount: true,
            ),

          if (firstOrderDiscount > 0)
            _buildRow(
              context,
              'Иные скидки',
              context.formatPrice(firstOrderDiscount, prefix: '−'),
              currency,
              isDiscount: true,
            ),

          if (checkout.bonusAmount > 0)
            _buildRow(
              context,
              'Бонусы',
              context.formatPrice(checkout.bonusAmount, prefix: '−'),
              currency,
              isDiscount: true,
            ),

          _buildRow(
            context,
            'Доставка',
            deliveryCost > 0
                ? context.formatPrice(deliveryCost)
                : const Text('Бесплатно'),
            currency,
            valueColor: deliveryCost > 0 ? null : context.colors.success,
          ),

          const SizedBox(height: 12),
          Divider(height: 1, color: context.colors.border),
          const SizedBox(height: 12),

          _buildRow(
            context,
            'К оплате',
            serverTotal != null
                ? context.formatPrice(
                    serverTotal,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: context.colors.brand,
                  )
                : const Text(
                    '—',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
            currency,
            isTotal: true,
          ),
        ],
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    String label,
    Widget value,
    CurrencyProvider currency, {
    bool isMuted = false,
    bool isDiscount = false,
    bool isTotal = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 20 : 15,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w400,
              color: isMuted
                  ? context.colors.textMuted
                  : context.colors.textPrimary,
            ),
          ),
          if (isTotal)
            value
          else
            DefaultTextStyle.merge(
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                fontFamily: currency.fontFamily,
                color:
                    valueColor ??
                    (isDiscount
                        ? context.colors.success
                        : context.colors.textPrimary),
              ),
              child: value,
            ),
        ],
      ),
    );
  }
}
