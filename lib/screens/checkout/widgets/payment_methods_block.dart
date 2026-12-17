// lib/screens/checkout/widgets/payment_methods_block.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/payment_method_meta.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

/// Способы оплаты (checkout): карта, Сплит, Подели, СБП.
class PaymentMethodsBlock extends StatefulWidget {
  /// Создаёт блок.
  const PaymentMethodsBlock({super.key});

  @override
  State<PaymentMethodsBlock> createState() => _PaymentMethodsBlockState();
}

class _PaymentMethodsBlockState extends State<PaymentMethodsBlock> {
  bool _showInstallments = false;

  /// P1: превращает серверный список id в карточки методов
  /// (fallback — _getAvailableMethods).
  List<Map<String, dynamic>> _methodsFromIds(List<String> ids) {
    final out = <Map<String, dynamic>>[];
    for (final id in ids) {
      final m = PaymentMethodMeta.of(id);
      if (m == null) continue;
      out.add({
        'id': id,
        'name': m.shortLabel ?? m.label,
        'icon': m.icon,
        'description': m.description,
      });
    }
    return out;
  }

  /// Шаг 3c/3d: methods_meta (SSOT DTO) — только available:true.
  /// cod — доп. клиентский фильтр (pickup-point / платный courier).
  List<Map<String, dynamic>> _methodsFromMeta(
    List<Map<String, dynamic>> meta,
    String deliveryMethod,
    double deliveryCost,
  ) {
    final isPoint = deliveryMethod == 'pickup-point';
    final isPaidCourier = deliveryMethod == 'courier' && deliveryCost > 0;
    final availableIds = <String>[];
    for (final m in meta) {
      final id = m['id']?.toString();
      if (id == null || m['available'] != true) continue;
      if (id == 'cod' && (isPoint || isPaidCourier)) continue;
      availableIds.add(id);
    }
    return _methodsFromIds(availableIds);
  }

  List<Map<String, dynamic>> _getAvailableMethods(
    String deliveryMethod,
    double deliveryCost,
    double subtotal,
    String currency, {
    Map<String, dynamic>? limits,
  }) {
    final total = subtotal + deliveryCost;
    // SSOT: лимиты с сервера (PaymentService::limits). Fallback УДАЛЁН.
    // limits == null -> podeli/split не показываем (сервер не прислал).
    final podeliMax = (limits?['podeli_max'] as num?)?.toDouble();
    final splitMax = (limits?['split_max'] as num?)?.toDouble();

    // 🔥 Для BYN и KZT — только оплата в валюте (invoice, имя с валютой)
    if (currency != 'RUB') {
      final meta = PaymentMethodMeta.of('invoice')!;
      return [
        {
          'id': 'invoice',
          'name': 'Оплата в $currency',
          'icon': meta.icon,
          'description': meta.description,
        },
      ];
    }

    // Фильтры → список id, метаданные — из PaymentMethodMeta.
    final ids = <String>[];
    // 🔥 При получении — только если доставка бесплатная и RUB
    final isFreeDelivery = deliveryCost == 0;
    if (isFreeDelivery &&
        (deliveryMethod == 'pickup-store' || deliveryMethod == 'courier')) {
      ids.add('cod');
    }
    ids.add('card'); // Картой онлайн — только RUB
    // Подели — только RUB и сумма ≤ podeli_max (SSOT: PaymentService::limits)
    if (podeliMax != null && total <= podeliMax) ids.add('podeli');
    // Сплит — только RUB и сумма ≤ split_max (SSOT: PaymentService::limits)
    if (splitMax != null && total <= splitMax) ids.add('yandex_split');

    return _methodsFromIds(ids);
  }

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutProvider>();
    final isYandexSplit = checkout.paymentMethod == 'yandex_split';
    final currency = context.watch<CurrencyProvider>();
    final cart = context.watch<CartProvider>();

    // P1 server-totals: методы из сервера (приоритет),
    // fallback — локальный фильтр.
    final methodsMeta = checkout.methodsMeta;
    final serverMethods = checkout.methodsAvailable;
    final methods = (methodsMeta != null && methodsMeta.isNotEmpty)
        ? _methodsFromMeta(
            methodsMeta,
            checkout.deliveryMethod,
            checkout.effectiveDeliveryCost,
          )
        : (serverMethods != null && serverMethods.isNotEmpty)
        ? _methodsFromIds(serverMethods)
        : _getAvailableMethods(
            checkout.deliveryMethod,
            checkout.effectiveDeliveryCost,
            cart.finalTotal,
            currency.currency,
            limits: checkout.limits,
          );

    // Автовыбор первого метода, если текущий недоступен
    if (methods.isNotEmpty &&
        !methods.any((m) => m['id'] == checkout.paymentMethod)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        checkout.setPaymentMethod(methods.first['id'] as String);
      });
    }

    if (methods.isEmpty) return const SizedBox();

    // Деньги: серверный total (SSOT). Fallback УДАЛЁН (правило 128).
    final total = checkout.serverTotal;
    if (total == null) return const SizedBox();
    // SSOT: график платежей с сервера (PaymentService::installments).
    // Fallback на клиенте УДАЛЁН (правило 128: сервер = источник).
    // Нет данных с сервера — блок Подели/Сплит не рендерим.
    final serverIns = checkout.installments;
    final amountsRaw = serverIns?['amounts'];
    final datesRaw = serverIns?['dates'];
    if (amountsRaw is! List || datesRaw is! List || datesRaw.isEmpty) {
      return const SizedBox();
    }
    final installments = amountsRaw
        .whereType<num>()
        .map((e) => e.toDouble())
        .toList();
    final labelsRaw = serverIns?['dates_labels'];
    final dates = (labelsRaw is List && labelsRaw.length == datesRaw.length)
        ? labelsRaw.map((d) => d.toString()).toList()
        : datesRaw.map((d) => d.toString()).toList();
    if (installments.isEmpty || dates.isEmpty) return const SizedBox();

    return Container(
      color: context.colors.surface,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Способ оплаты',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          ...methods.map((m) {
            final isSelected = checkout.paymentMethod == m['id'];
            final iconPath = m['icon'] as String;
            final isSvg = iconPath.endsWith('.svg');
            final isPng = iconPath.endsWith('.png');

            return GestureDetector(
              onTap: () {
                checkout.setPaymentMethod(m['id'] as String);
                setState(
                  () => _showInstallments =
                      m['id'] == 'podeli' || m['id'] == 'yandex_split',
                );
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isSelected
                        ? context.colors.brand
                        : context.colors.surfaceAlt,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  color: isSelected
                      ? context.colors.brandLight
                      : context.colors.surface,
                ),
                child: Row(
                  children: [
                    // PNG-логотипы (Подели, Сплит, Тинькофф) —
                    // без фоновой плашки,
                    // чтобы прозрачный PNG не «сливался» с цветом плашки.
                    // SVG/иконки — с плашкой (у них colorFilter).
                    Container(
                      width: 44,
                      height: 44,
                      decoration: isPng
                          ? null
                          : BoxDecoration(
                              color: isSelected
                                  ? context.colors.brandLight
                                  : context.colors.surfaceAlt,
                              borderRadius: BorderRadius.circular(12),
                            ),
                      child: Center(
                        child: isSvg
                            ? SvgPicture.asset(
                                iconPath,
                                width: 24,
                                height: 24,
                                colorFilter: ColorFilter.mode(
                                  isSelected
                                      ? Colors.black
                                      : context.colors.textPrimary,
                                  BlendMode.srcIn,
                                ),
                              )
                            : isPng
                            ? Image.asset(
                                iconPath,
                                width: 36,
                                height: 36,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.payment,
                                  size: 24,
                                  color: context.colors.textMuted,
                                ),
                              )
                            : Icon(
                                Icons.payment,
                                size: 24,
                                color: isSelected
                                    ? Colors.black
                                    : context.colors.textPrimary,
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m['name'] as String,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          if (m['description'] != null)
                            Text(
                              m['description'] as String,
                              style: TextStyle(
                                fontSize: 13,
                                color: context.colors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? context.colors.brand
                              : context.colors.border,
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? Center(
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: context.colors.brand,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            );
          }),

          if (_showInstallments &&
              (checkout.paymentMethod == 'podeli' ||
                  checkout.paymentMethod == 'yandex_split'))
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      context.formatPrice(
                        total,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.surfaceAlt,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isYandexSplit ? 'от 2 до 6 платежей' : '4 платежа',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: installments.asMap().entries.map((e) {
                      final index = e.key;
                      final amount = e.value;
                      final isActive = index == 0;
                      return Expanded(
                        child: Column(
                          children: [
                            Container(
                              height: 5,
                              decoration: BoxDecoration(
                                color: isActive
                                    ? (isYandexSplit
                                          ? const Color(0xFF4CAF50)
                                          : const Color(0xFFEE3124))
                                    : context.colors.border,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              dates[index],
                              style: TextStyle(
                                fontSize: 12,
                                color: isActive
                                    ? context.colors.textPrimary
                                    : context.colors.textMuted,
                                fontWeight: isActive
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 4),
                            context.formatPrice(
                              amount,
                              fontWeight: FontWeight.w700,
                              color: context.colors.textPrimary,
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.only(top: 10),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: context.colors.border),
                      ),
                    ),
                    child: Text(
                      isYandexSplit
                          ? 'Точный график зависит от решения Яндекса'
                          : 'Первые 2 недели — беспроцентный период',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: context.colors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          if (checkout.paymentMethod == 'invoice')
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFE8A3)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Оплата через «Оплати»',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF595959),
                        height: 1.5,
                      ),
                      children: [
                        TextSpan(text: 'Перевод в валюте покупателя. '),
                        TextSpan(
                          text:
                              'После оформления будет создан чат в приложении',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        TextSpan(
                          text:
                              ' для согласования оплаты. '
                              'Может взиматься комиссия.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
