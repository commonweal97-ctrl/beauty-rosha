import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Стек превью-картинок товаров в заказе.
///
/// - 1 фото: крупная, без наклона
/// - 2 фото: стопка с лёгким наклоном
/// - 3+ фото: стопка + бейдж с количеством оставшихся
class OrderPreviewImagesStack extends StatelessWidget {
  /// Создаёт стек изображений.
  const OrderPreviewImagesStack({required this.images, super.key});

  /// URL изображений товаров.
  final List<String> images;

  @override
  Widget build(BuildContext context) {
    final count = images.length;

    if (count == 1) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 76,
          height: 100,
          decoration: BoxDecoration(
            color: context.colors.surfaceAlt,
            border: Border.all(color: context.colors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ImageLoader(
            imageUrl: images.first,
            width: 76,
            height: 100,
            borderRadius: 12,
          ),
        ),
      );
    }

    // 2+ фото — стопка
    final visible = images.take(2).toList();
    final extra = count - 2;

    return SizedBox(
      width: 84,
      height: 108,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Задняя карточка
          Positioned(
            left: 0,
            top: 14,
            child: Transform.rotate(
              angle: -0.08,
              child: _StackCard(url: visible[0]),
            ),
          ),
          // Передняя карточка
          Positioned(
            right: 0,
            top: 0,
            child: Transform.rotate(
              angle: 0.10,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _StackCard(url: visible[1]),
                  if (extra > 0)
                    Positioned(
                      right: -6,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.brand,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text(
                          '+$extra',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StackCard extends StatelessWidget {
  const _StackCard({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      height: 92,
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.colors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ImageLoader(
          imageUrl: url,
          width: 68,
          height: 92,
          borderRadius: 12,
        ),
      ),
    );
  }
}
