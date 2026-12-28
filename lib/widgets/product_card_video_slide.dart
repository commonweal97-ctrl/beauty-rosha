// lib/widgets/product_card_video_slide.dart
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/video_focus_controller.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/widgets/skeletons/skeleton_box.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// SSOT: fit видео в карточке (как web: object-fit cover, top center).
const BoxFit kCardVideoFit = BoxFit.cover;

/// SSOT: выравнивание видео в карточке (как web: object-position center top).
const Alignment kCardVideoAlignment = Alignment.topCenter;

/// Слайд видео в медиа-блоке карточки товара.
class ProductCardVideoSlide extends StatelessWidget {
  /// Создаёт слайд видео.
  const ProductCardVideoSlide({
    required this.product,
    required this.active,
    required this.videoFocus,
    required this.videoKey,
    super.key,
  });

  /// Товар.
  final Product product;

  /// Активно ли видео (играет в фокусном ряду).
  final bool active;

  /// Контроллер фокуса видео.
  final VideoFocusController? videoFocus;

  /// Ключ карточки в пуле видео.
  final GlobalKey videoKey;

  @override
  Widget build(BuildContext context) {
    final videoFocus = this.videoFocus;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (product.allImages.isNotEmpty)
          AppCachedImage(
            imageUrl: product.imageUrlCard,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
            fadeInDuration: Duration.zero,
            placeholder: (_, _) =>
                const SkeletonBox(height: double.infinity, borderRadius: 0),
            errorWidget: (_, _, _) => AppCachedImage(
              imageUrl: product.imageUrl,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
              fadeInDuration: Duration.zero,
              errorWidget: (_, _, _) =>
                  const SkeletonBox(height: double.infinity, borderRadius: 0),
            ),
          )
        else
          Container(color: context.colors.surfaceAlt),

        if (active &&
            videoFocus != null &&
            videoFocus.pool.isInitialized(videoKey) &&
            videoFocus.pool.controller(videoKey) != null)
          AnimatedOpacity(
            opacity: 1,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child: ClipRect(
              child: FittedBox(
                fit: kCardVideoFit,
                alignment: kCardVideoAlignment,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: videoFocus.pool.controller(videoKey)!.value.size.width,
                  height: videoFocus.pool
                      .controller(videoKey)!
                      .value
                      .size
                      .height,
                  child: VideoPlayer(videoFocus.pool.controller(videoKey)!),
                ),
              ),
            ),
          ),

        Positioned(
          top: 6,
          left: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'Видео',
              style: TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
