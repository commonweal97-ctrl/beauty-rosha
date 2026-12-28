import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// Слайд видео в галерее товара (загрузка/плеер с оверлеями).
class ProductGalleryVideoSlide extends StatelessWidget {
  /// Создаёт слайд видео.
  const ProductGalleryVideoSlide({
    required this.images,
    required this.videoController,
    required this.videoInitialized,
    required this.isVideoPlaying,
    required this.onTogglePlayPause,
    required this.onToggleFullScreen,
    required this.onToggleMute,
    super.key,
  });

  /// Изображения товара (первое — постер до загрузки видео).
  final List<String> images;

  /// Контроллер видео (может быть null).
  final VideoPlayerController? videoController;

  /// Инициализировано ли видео.
  final bool videoInitialized;

  /// Играет ли видео.
  final bool isVideoPlaying;

  /// Пауза/воспроизведение.
  final VoidCallback onTogglePlayPause;

  /// Полноэкранный режим.
  final VoidCallback onToggleFullScreen;

  /// Переключение звука.
  final VoidCallback onToggleMute;

  @override
  Widget build(BuildContext context) {
    // Пока видео не загружено — показываем poster (первую картинку товара),
    // а не пустой/чёрный экран.
    if (!videoInitialized || videoController == null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          if (images.isNotEmpty)
            ImageLoader(
              imageUrl: images.first,
              width: double.infinity,
              height: double.infinity,
            )
          else
            Container(color: context.colors.surfaceAlt),
          // Затемнение для видимости индикатора
          Container(color: Colors.black.withValues(alpha: 0.15)),
          const Center(
            child: SizedBox(
              width: 36,
              height: 36,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
            ),
          ),
          // Плашка «Видео» уже здесь — пользователь понимает, что грузится
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.play_circle_outline,
                    color: Colors.white,
                    size: 14,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Видео',
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTogglePlayPause,
      child: Stack(
        fit: StackFit.expand,
        children: [
          VideoPlayer(videoController!),
          if (!isVideoPlaying)
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isVideoPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Видео',
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 12,
            right: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: onToggleMute,
                  child: Container(
                    width: 36,
                    height: 36,
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      (videoController?.value.volume ?? 0) > 0
                          ? Icons.volume_up
                          : Icons.volume_off,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onToggleFullScreen,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.fullscreen,
                      color: Colors.white,
                      size: 20,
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
