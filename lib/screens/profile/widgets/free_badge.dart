// lib/screens/profile/widgets/free_badge.dart
import 'package:flutter/material.dart';

/// Бейдж «Бесплатно» (доставка).
class FreeBadge extends StatelessWidget {
  /// Создаёт бейдж.
  const FreeBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'Бесплатно',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF2E7D32),
        ),
      ),
    );
  }
}
