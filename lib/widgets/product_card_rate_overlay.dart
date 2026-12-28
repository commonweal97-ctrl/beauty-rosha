// lib/widgets/product_card_rate_overlay.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:material_ui/material_ui.dart';

/// Оверлей «Оценить товар» поверх фото в карточке.
class ProductCardRateOverlay extends StatefulWidget {
  /// Создаёт оверлей оценки.
  const ProductCardRateOverlay({
    required this.product,
    required this.onRate,
    required this.onDismiss,
    super.key,
  });

  /// Товар.
  final Product product;

  /// Тап «Оценить».
  final VoidCallback onRate;

  /// Закрыть оверлей.
  final VoidCallback onDismiss;

  @override
  State<ProductCardRateOverlay> createState() => _ProductCardRateOverlayState();
}

class _ProductCardRateOverlayState extends State<ProductCardRateOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnim;
  late Animation<double> _opacityAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnim = Tween<double>(begin: 1, end: 1.08).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _opacityAnim = Tween<double>(begin: 0.6, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return GestureDetector(
          onTap: widget.onRate,
          behavior: HitTestBehavior.opaque,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Opacity(
                    opacity: _opacityAnim.value.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: _scaleAnim.value,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.star_rounded,
                                size: 28,
                                color: context.colors.border,
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.star_rounded,
                                size: 28,
                                color: context.colors.border,
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.star_rounded,
                                size: 28,
                                color: context.colors.border,
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.star_rounded,
                                size: 28,
                                color: context.colors.border,
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.star_rounded,
                                size: 28,
                                color: context.colors.border,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.surface,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              'Оценить товар',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: context.colors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: GestureDetector(
                    onTap: widget.onDismiss,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
