// lib/widgets/product/podeli_banner.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/widgets/product/podeli_sheet.dart';
import 'package:flutter/material.dart';

/// Баннер «Подели» (оплата частями).
class PodeliBanner extends StatelessWidget {
  /// Создаёт [PodeliBanner].
  const PodeliBanner({
    required this.price,
    super.key,
    this.productImage,
    this.podeli,
  });

  /// Цена товара.
  final double price;

  /// Картинка товара (для превью).
  final String? productImage;

  /// SSOT: график Подели с сервера (installments) + лимит.
  final Map<String, dynamic>? podeli;

  /// Платёж с сервера (installments.amount). Нет — баннер скрыт.
  double? get _monthlyPayment {
    final ins = podeli?['installments'];
    if (ins is Map && ins['amount'] is num) {
      return (ins['amount'] as num).toDouble();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final monthly = _monthlyPayment;
    if (monthly == null) return const SizedBox.shrink();
    return GestureDetector(
      onTap: () {
        PodeliSheet.show(
          context,
          price: price,
          productImage: productImage,
          podeli: podeli,
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Container(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              // Иконка Подели
              Image.asset(
                'assets/payment/logo_podeli.png',
                width: 28,
                height: 28,
              ),
              const SizedBox(width: 12),
              // Текст
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Подели на 4 платежа',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          'Без переплат, первый платёж ',
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textMuted,
                          ),
                        ),
                        context.formatPrice(
                          monthly,
                          fontSize: 13,
                          color: context.colors.textMuted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // 🔥 Стрелка по центру справа
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(
                  Icons.chevron_right,
                  color: context.colors.textMuted,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
