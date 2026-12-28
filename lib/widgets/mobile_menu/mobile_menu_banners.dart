import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Большой (featured) баннер мобильного меню.
class MobileMenuFeaturedBanner extends StatelessWidget {
  /// Создаёт большой баннер.
  const MobileMenuFeaturedBanner({
    required this.imageUrl,
    required this.onTap,
    super.key,
  });

  /// URL изображения баннера.
  final String imageUrl;

  /// Обработка нажатия.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ImageLoader(
                imageUrl: imageUrl,
                width: double.infinity,
                height: double.infinity,
              ),
              // Градиент для читаемости текста слева
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.6],
                  ),
                ),
              ),
              // Текст поверх
              Positioned(
                left: 15,
                top: 0,
                bottom: 0,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: MediaQuery.of(context).size.width * 0.45,
                    child: const Text(
                      'Твой сервис\nонлайн-записи',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontWeight: FontWeight.w700,
                        fontSize: 24,
                        height: 1.1,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 2),
                            blurRadius: 4,
                            color: Colors.black38,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Средний (medium) баннер мобильного меню.
class MobileMenuMediumBanner extends StatelessWidget {
  /// Создаёт средний баннер.
  const MobileMenuMediumBanner({
    required this.imageUrl,
    required this.title,
    required this.isIconsPreloading,
    required this.onTap,
    super.key,
  });

  /// URL изображения баннера.
  final String imageUrl;

  /// Заголовок поверх баннера.
  final String title;

  /// Идёт ли предзагрузка иконок (показывать скелетон).
  final bool isIconsPreloading;

  /// Обработка нажатия.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (isIconsPreloading) {
      return const SkeletonBox(
        height: double.infinity,
        width: double.infinity,
        borderRadius: 16,
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 1 / 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ImageLoader(
                imageUrl: imageUrl,
                width: double.infinity,
                height: double.infinity,
              ),
              // Текст поверх
              Positioned(
                left: 15,
                top: 15,
                right: 15,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    height: 1.1,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        offset: Offset(0, 2),
                        blurRadius: 4,
                        color: Colors.black45,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
