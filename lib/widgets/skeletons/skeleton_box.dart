import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Единый источник скеллетонов по всему проекту.
///
/// Заменяет дубли: ShimmerBox (product_card.dart + image_loader.dart),
/// ProductCardSkeleton, BannerSkeleton, QuickActionsSkeleton
/// (см. product_card.dart).
///
/// Размеры ДОЛЖНЫ совпадать с реальными элементами — иначе скачок (CLS):
/// - ProductCardSkeleton → AspectRatio(1000/1350) как ProductCard;
/// - BannerSkeleton → height: 160 как BannerCarousel.

/// Базовый shimmer-блок. Алиас ShimmerBox (обратная совместимость).
/// Skeleton-заглушка (мерцающий прямоугольник).
class SkeletonBox extends StatefulWidget {
  /// Создаёт [SkeletonBox].
  const SkeletonBox({
    super.key,
    this.height,
    this.width,
    this.borderRadius = 8,
    this.baseColor,
    this.highlightColor,
  });

  /// Высота (null = по контенту).
  final double? height;

  /// Ширина (null = по контенту).
  final double? width;

  /// Радиус скругления.
  final double borderRadius;

  /// Базовый цвет градиента (null — surfaceAlt).
  final Color? baseColor;

  /// Цвет блика градиента (null — border).
  final Color? highlightColor;
  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: -1, end: 1).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _animation,
    builder: (context, child) => Container(
      height: widget.height,
      width: widget.width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        gradient: LinearGradient(
          begin: Alignment(_animation.value - 1, 0),
          end: Alignment(_animation.value + 1, 0),
          colors: [
            widget.baseColor ?? context.colors.surfaceAlt,
            widget.highlightColor ?? context.colors.border,
            widget.baseColor ?? context.colors.surfaceAlt,
          ],
        ),
      ),
    ),
  );
}

/// Скеллетон карточки товара — ТОЧНО как ProductCard:
/// AspectRatio(1000/1350) для изображения + текстовые плейсхолдеры.
/// Skeleton карточки товара.
class ProductCardSkeleton extends StatelessWidget {
  /// Создаёт [ProductCardSkeleton].
  const ProductCardSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Container(
    color: context.colors.surface,
    padding: const EdgeInsets.all(8),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // AspectRatio 1000/1350 — как реальный ProductCard (product_card.dart:216-217)
        AspectRatio(
          aspectRatio: 1000 / 1350,
          child: SkeletonBox(borderRadius: 20),
        ),
        SizedBox(height: 10),
        SkeletonBox(height: 18, width: 80, borderRadius: 6),
        SizedBox(height: 6),
        SkeletonBox(height: 14, width: 100, borderRadius: 4),
        SizedBox(height: 4),
        SkeletonBox(height: 14, width: 70, borderRadius: 4),
      ],
    ),
  );
}

/// Скеллетон баннера — ТОЧНО height: 160, как BannerCarousel
/// (banner_carousel.dart:193, 221).
/// Skeleton баннера.
class BannerSkeleton extends StatelessWidget {
  /// Создаёт [BannerSkeleton].
  const BannerSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: const SkeletonBox(height: 160, borderRadius: 16),
  );
}

/// Скеллетон быстрых действий — 5 элементов по 60x60 (центральный),
/// 28x28 + 40x10 (крайние).
/// Skeleton быстрых действий.
class QuickActionsSkeleton extends StatelessWidget {
  /// Создаёт [QuickActionsSkeleton].
  const QuickActionsSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildSkeletonAction(),
        _buildSkeletonAction(),
        const SkeletonBox(height: 60, width: 60, borderRadius: 16),
        _buildSkeletonAction(),
        _buildSkeletonAction(),
      ],
    ),
  );
  Widget _buildSkeletonAction() => const Column(
    children: [
      SkeletonBox(height: 28, width: 28),
      SizedBox(height: 4),
      SkeletonBox(height: 10, width: 40, borderRadius: 3),
    ],
  );
}
