import 'dart:io';

import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/rate_product/rate_product_bonus_badge.dart';
import 'package:beauty_rosha/widgets/rate_product/rate_product_helpers.dart';
import 'package:material_ui/material_ui.dart';

/// Секция загрузки медиа (фото или видео) в шторке оценки.
class RateProductMediaSection extends StatelessWidget {
  /// Создаёт секцию медиа.
  const RateProductMediaSection({
    required this.title,
    required this.icon,
    required this.isVideo,
    required this.onTap,
    required this.bonus,
    required this.isActive,
    required this.hasFiles,
    required this.photos,
    required this.isEdit,
    this.existingPhotos,
    super.key,
  });

  /// Заголовок секции.
  final String title;

  /// Иконка пустого состояния.
  final IconData icon;

  /// Секция для видео.
  final bool isVideo;

  /// Открывает выбор медиа.
  final VoidCallback onTap;

  /// Бонус за загрузку медиа.
  final int bonus;

  /// Доступна ли загрузка.
  final bool isActive;

  /// Есть ли уже прикреплённые файлы.
  final bool hasFiles;

  /// Новые (локально выбранные) фото.
  final List<File> photos;

  /// Режим редактирования отзыва.
  final bool isEdit;

  /// Уже загруженные фото (URL).
  final List<String>? existingPhotos;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: context.colors.textPrimary,
                ),
              ),
            ),
            if (bonus > 0)
              RateProductBonusBadge(bonus: bonus, isActive: hasFiles),
          ],
        ),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: isActive ? onTap : null,
          child: Opacity(
            opacity: isActive ? 1.0 : 0.5,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: isActive
                    ? context.colors.surfaceAlt
                    : context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasFiles
                      ? context.colors.brand
                      : (isActive
                            ? context.colors.border
                            : context.colors.border),
                ),
              ),
              child: Column(
                children: [
                  if (hasFiles)
                    Column(
                      children: [
                        if (isVideo)
                          Container(
                            width: double.infinity,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.play_circle,
                                size: 48,
                                color: context.colors.brand,
                              ),
                            ),
                          )
                        else
                          SizedBox(
                            height: 120,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              shrinkWrap: true,
                              itemCount:
                                  (existingPhotos?.length ?? 0) +
                                  photos.length +
                                  (photos.length < 5 ? 1 : 0),
                              itemBuilder: (context, index) {
                                final totalExisting =
                                    existingPhotos?.length ?? 0;

                                if (index < totalExisting) {
                                  return Container(
                                    width: 80,
                                    height: 120,
                                    margin: const EdgeInsets.only(left: 8),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      image: DecorationImage(
                                        image: AppCachedImageProvider(
                                          rateProductImageUrl(
                                            existingPhotos![index],
                                          ),
                                        ),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  );
                                }

                                final newIndex = index - totalExisting;
                                if (newIndex >= photos.length) {
                                  return GestureDetector(
                                    onTap: onTap,
                                    child: Container(
                                      width: 80,
                                      height: 120,
                                      margin: const EdgeInsets.only(left: 8),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: context.colors.border,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Center(
                                        child: Icon(
                                          Icons.add,
                                          color: context.colors.textMuted,
                                        ),
                                      ),
                                    ),
                                  );
                                }

                                return Container(
                                  width: 80,
                                  height: 120,
                                  margin: const EdgeInsets.only(left: 8),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    image: DecorationImage(
                                      image: FileImage(photos[newIndex]),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        const SizedBox(height: 12),
                        Text(
                          isEdit
                              ? 'Нажмите, чтобы добавить ещё'
                              : 'Нажмите, чтобы изменить',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: context.colors.surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        size: 28,
                        color: isActive
                            ? context.colors.textMuted
                            : context.colors.textDisabled,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isActive ? 'Нажмите, чтобы загрузить' : 'Недоступно',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isActive
                            ? context.colors.textPrimary
                            : context.colors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isActive
                          ? 'или перетащите файл сюда'
                          : 'Сначала напишите текст',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
