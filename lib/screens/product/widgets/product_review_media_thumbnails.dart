// lib/screens/product/widgets/product_review_media_thumbnails.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/product/product_review_media.dart';
import 'package:material_ui/material_ui.dart';

/// Миниатюра видео отзыва.
class ReviewVideoThumbnail extends StatelessWidget {
  /// Создаёт миниатюру видео.
  const ReviewVideoThumbnail({
    required this.videoPreview,
    required this.onTap,
    super.key,
  });

  /// URL превью.
  final String? videoPreview;

  /// Обработчик нажатия.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(6),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (videoPreview != null && videoPreview!.isNotEmpty)
                Image.network(
                  reviewImageUrl(videoPreview!),
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                )
              else
                Container(color: Colors.black),
              Center(
                child: Icon(
                  Icons.play_circle_fill,
                  color: context.colors.surface,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Миниатюра фото отзыва.
class ReviewPhotoThumbnail extends StatelessWidget {
  /// Создаёт миниатюру фото.
  const ReviewPhotoThumbnail({
    required this.photo,
    required this.onTap,
    super.key,
  });

  /// URL фото.
  final String photo;

  /// Обработчик нажатия.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.network(
          reviewImageUrl(photo),
          width: 56,
          height: 56,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
