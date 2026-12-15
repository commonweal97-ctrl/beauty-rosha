import 'package:flutter/material.dart';

/// Статус оплаты заказа (пилюля): «Оплачен» (зелёная) / «Не оплачен» (жёлтая).
class OrderStatusPill extends StatelessWidget {
  /// Создаёт [OrderStatusPill].
  const OrderStatusPill({required this.text, required this.isPaid, super.key});

  /// Текст статуса.
  final String text;

  /// Оплачен ли заказ.
  final bool isPaid;

  @override
  Widget build(BuildContext context) {
    final bg = isPaid ? const Color(0xFFE8F5E9) : const Color(0xFFFFF8E1);
    final fg = isPaid ? const Color(0xFF2E7D32) : const Color(0xFFF57F17);
    final icon = isPaid ? Icons.check_circle_rounded : Icons.schedule_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: fg,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
