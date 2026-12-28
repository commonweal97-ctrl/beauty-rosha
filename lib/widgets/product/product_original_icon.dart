import 'package:material_ui/material_ui.dart';

/// SSOT: иконка «Оригинал» (verified, синий) — ProductCard, WaitlistItem.
class ProductOriginalIcon extends StatelessWidget {
  /// Создаёт иконку.
  const ProductOriginalIcon({super.key, this.size = 14});

  /// Размер.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(Icons.verified, size: size, color: const Color(0xFF2F80ED));
  }
}
