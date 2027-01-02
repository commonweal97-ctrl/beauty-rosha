// lib/screens/profile/assistant_chat/product_row.dart
// Карточка товара в ответе ассистента (клик -> ProductDetailScreen).
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/assistant_message.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:material_ui/material_ui.dart';

/// Строка товара (image + name + price).
class ProductRow extends StatelessWidget {
  /// Создаёт [ProductRow].
  const ProductRow({required this.product, super.key});

  /// Товар.
  final AssistantProduct product;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: InkWell(
        onTap: () {
          if (product.slug.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ProductDetailScreen(slug: product.slug),
              ),
            );
          }
        },
        child: Row(
          children: [
            if (product.mainImage != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  CdnService.imageUrl(product.mainImage),
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(
                    '${product.displayPrice.toStringAsFixed(0)} ₽',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.brand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
