import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/skeletons/skeleton_box.dart';
import 'package:material_ui/material_ui.dart';

/// Скелетон карточки отзыва (загрузка).
class ReviewCardSkeleton extends StatelessWidget {
  /// Создаёт скелетон.

  const ReviewCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(height: 128, width: 96, borderRadius: 12),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(height: 24, width: 100, borderRadius: 4),
                SizedBox(height: 8),
                SkeletonBox(height: 28, width: 200, borderRadius: 6),
                SizedBox(height: 8),
                SkeletonBox(height: 22, width: 120, borderRadius: 4),
                SizedBox(height: 12),
                Row(
                  children: [
                    SkeletonBox(height: 36, width: 36, borderRadius: 18),
                    SizedBox(width: 8),
                    SkeletonBox(height: 36, width: 36, borderRadius: 18),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
