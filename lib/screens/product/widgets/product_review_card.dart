// lib/screens/product/widgets/product_review_card.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/product/product_review_media.dart';
import 'package:beauty_rosha/screens/product/widgets/product_review_media_section.dart';
import 'package:beauty_rosha/screens/product/widgets/product_review_media_thumbnails.dart';
import 'package:material_ui/material_ui.dart';

/// Карточка отзыва.
class ProductReviewCard extends StatelessWidget {
  /// Создаёт карточку отзыва.
  const ProductReviewCard({
    required this.review,
    required this.onOpenMedia,
    super.key,
  });

  /// Данные отзыва.
  final Map<String, dynamic> review;

  /// Открыть медиа.
  final ReviewMediaOpenCallback onOpenMedia;

  @override
  Widget build(BuildContext context) {
    final userName = formatReviewUserName(review['user_name']?.toString());
    final rating = asInt(review['rating']) ?? 0;
    final text = review['text']?.toString() ?? '';
    final pros = review['pros']?.toString() ?? '';
    final cons = review['cons']?.toString() ?? '';
    final createdAt = review['created_at']?.toString() ?? '';
    final isPinned = review['is_pinned'] == 1 || review['is_pinned'] == true;
    final photos = asList<String>(review['photos']) ?? [];
    final video = review['video']?.toString();
    final videoPreview = review['video_preview']?.toString();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: context.colors.surfaceAlt,
                radius: 16,
                child: Text(
                  userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        if (createdAt.isNotEmpty)
                          Text(
                            createdAt.length >= 10
                                ? createdAt.substring(0, 10)
                                : createdAt,
                            style: TextStyle(
                              fontSize: 11,
                              color: context.colors.textMuted,
                            ),
                          ),
                        if (isPinned) ...[
                          if (createdAt.isNotEmpty) const SizedBox(width: 8),
                          Icon(
                            Icons.push_pin,
                            size: 12,
                            color: context.colors.brand,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Закреплён',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: context.colors.brand,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: List.generate(
                  5,
                  (i) => Text(
                    i < (asInt(rating) ?? 0) ? '★' : '☆',
                    style: TextStyle(
                      fontSize: 16,
                      color: i < (asInt(rating) ?? 0)
                          ? context.colors.warning
                          : context.colors.border,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (pros.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildLabeledText(context, 'Достоинства', pros),
          ],
          if (cons.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildLabeledText(context, 'Недостатки', cons),
          ],
          if (text.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildLabeledText(context, 'Комментарий', text),
          ],
          if (video != null || photos.isNotEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (video != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ReviewVideoThumbnail(
                        videoPreview: videoPreview,
                        onTap: () => onOpenMedia(video, isVideo: true),
                      ),
                    ),
                  ...photos.map(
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
        ],
      ),
    );
  }

  Widget _buildLabeledText(BuildContext context, String label, String text) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: context.colors.textMuted,
            ),
          ),
          TextSpan(
            text: text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: context.colors.textPrimary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
