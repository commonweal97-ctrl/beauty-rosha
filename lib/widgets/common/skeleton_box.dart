import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

/// Единый источник скеллетонов по всему проекту.
///
/// Заменяет дубли: ShimmerBox (product_card.dart + image_loader.dart),
/// ProductCardSkeleton, BannerSkeleton, QuickActionsSkeleton (product_card.dart).
///
/// Размеры ДОЛЖНЫ совпадать с реальными элементами — иначе скачок (CLS):
/// - ProductCardSkeleton → AspectRatio(1000/1350) как ProductCard;
/// - BannerSkeleton → height: 160 как BannerCarousel.

/// Базовый shimmer-блок. Алиас ShimmerBox (обратная совместимость).
class SkeletonBox extends StatefulWidget {
  final double? height;
  final double? width;
  final double borderRadius;
  const SkeletonBox({super.key, this.height, this.width, this.borderRadius = 8});
  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

/// Обратная совместимость: старые вызовы `ShimmerBox(...)` продолжают работать.
@Deprecated('Use SkeletonBox instead')
class ShimmerBox extends SkeletonBox {
  const ShimmerBox({super.key, super.height, super.width, super.borderRadius = 8});
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 1200), vsync: this)..repeat(reverse: true);
    _animation = Tween<double>(begin: -1.0, end: 1.0).animate(_controller);
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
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
              colors: [context.colors.surfaceAlt, context.colors.border, context.colors.surfaceAlt],
            ),
          ),
        ),
      );
}

/// Скеллетон карточки товара — ТОЧНО как ProductCard:
/// AspectRatio(1000/1350) для изображения + текстовые плейсхолдеры.
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Container(
        color: context.colors.surface,
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // AspectRatio 1000/1350 — как реальный ProductCard (product_card.dart:216-217)
            const AspectRatio(
              aspectRatio: 1000 / 1350,
              child: SkeletonBox(borderRadius: 20),
            ),
            const SizedBox(height: 10),
            const SkeletonBox(height: 18, width: 80, borderRadius: 6),
            const SizedBox(height: 6),
            const SkeletonBox(height: 14, width: 100, borderRadius: 4),
            const SizedBox(height: 4),
            const SkeletonBox(height: 14, width: 70, borderRadius: 4),
          ],
        ),
      );
}

/// Скеллетон баннера — ТОЧНО height: 160, как BannerCarousel (banner_carousel.dart:193, 221).
class BannerSkeleton extends StatelessWidget {
  const BannerSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: const SkeletonBox(height: 160, borderRadius: 16),
      );
}

/// Скеллетон быстрых действий — 5 элементов по 60x60 (центральный), 28x28 + 40x10 (крайние).
class QuickActionsSkeleton extends StatelessWidget {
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
          SkeletonBox(height: 28, width: 28, borderRadius: 8),
          SizedBox(height: 4),
          SkeletonBox(height: 10, width: 40, borderRadius: 3),
        ],
      );
}
