import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/color_utils.dart';
import 'package:beauty_rosha/models/product_badge.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Бейдж товара, накладываемый на галерею (цвет/иконка/текст).
class ProductGalleryBadge extends StatelessWidget {
  /// Создаёт бейдж галереи.
  const ProductGalleryBadge({required this.badge, super.key});

  /// Бейдж товара (SSOT).
  final ProductBadge badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: hexToColor(badge.color, fallback: context.colors.brand),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge.icon.isNotEmpty) ...[
            SvgPicture.string(
              badge.icon,
              width: 14,
              height: 14,
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            badge.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
