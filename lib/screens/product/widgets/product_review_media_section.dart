// lib/screens/product/widgets/product_review_media_section.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/product/widgets/product_review_media_thumbnails.dart';
import 'package:material_ui/material_ui.dart';

/// Колбэк открытия медиа отзыва.
typedef ReviewMediaOpenCallback =
    void Function(String mediaUrl, {required bool isVideo});

/// Блок «Фото и видео» над списком отзывов.
class ProductReviewMediaSection extends StatelessWidget {
  /// Создаёт блок медиа.
  const ProductReviewMediaSection({
    required this.reviews,
    required this.onOpenMedia,
    super.key,
  });

  /// Отзывы.
  final List<Map<String, dynamic>> reviews;

  /// Открыть медиа.
  final ReviewMediaOpenCallback onOpenMedia;

  @override
  Widget build(BuildContext context) {
    final allVideos = <Map<String, String>>[];
    final allPhotos = <String>[];
    for (final review in reviews) {
      if (review['video'] != null && review['video'].toString().isNotEmpty) {
        allVideos.add({
          'video': review['video'].toString(),
          'preview': (review['video_preview'] ?? '').toString(),
        });
      }
      if (review['photos'] is List) {
        allPhotos.addAll(asList<String>(review['photos']) ?? []);
      }
    }

    if (allVideos.isEmpty && allPhotos.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Фото и видео',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                ...allVideos.map(
                  (v) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ReviewVideoThumbnail(
                      videoPreview: v['preview'],
                      onTap: () => onOpenMedia(v['video']!, isVideo: true),
                    ),
                  ),
                ),
                ...allPhotos.map(
                  (photo) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ReviewPhotoThumbnail(
                      photo: photo,
                      onTap: () => onOpenMedia(photo, isVideo: false),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
