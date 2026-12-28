import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/skeletons/skeleton_box.dart';
import 'package:material_ui/material_ui.dart';

/// Скелетон-заглушка превью заказа во время загрузки.
class OrderPreviewSkeleton extends StatelessWidget {
  /// Создаёт скелетон.
  const OrderPreviewSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Заказы',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(height: 24, width: 180, borderRadius: 6),
                      SizedBox(height: 12),
                      SkeletonBox(height: 18, width: 140, borderRadius: 6),
                      SizedBox(height: 8),
                      SkeletonBox(height: 16, borderRadius: 6),
                      SizedBox(height: 8),
                      SkeletonBox(height: 14, width: 100, borderRadius: 6),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 72,
                  height: 104,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        top: 14,
                        child: Transform.rotate(
                          angle: -0.08,
                          child: const SkeletonBox(
                            height: 82,
                            width: 60,
                            borderRadius: 10,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Transform.rotate(
                          angle: 0.10,
                          child: const SkeletonBox(
                            height: 82,
                            width: 60,
                            borderRadius: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const SkeletonBox(height: 16, width: 120, borderRadius: 6),
          ],
        ),
      ),
    );
  }
}
