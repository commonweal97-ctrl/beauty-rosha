import 'package:beauty_rosha/core/app_cache_manager.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

export 'package:cached_network_image/cached_network_image.dart'
    show CachedNetworkImageProvider;

/// SSOT-обёртка над [CachedNetworkImage]: всегда через
/// [AppCacheManager.instance] (лимит 200 файлов / 14 дней — P0-8 iOS).
class AppCachedImage extends StatelessWidget {
  /// Создаёт обёртку.
  const AppCachedImage({
    required this.imageUrl,
    super.key,
    this.placeholder,
    this.errorWidget,
    this.fit,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.fadeInDuration = const Duration(milliseconds: 300),
    this.fadeOutDuration = const Duration(milliseconds: 200),
    this.memCacheWidth,
    this.memCacheHeight,
    this.filterQuality = FilterQuality.medium,
    this.maxWidthDiskCache,
    this.maxHeightDiskCache,
  });

  /// URL.
  final String imageUrl;

  /// Плейсхолдер.
  final Widget Function(BuildContext, String)? placeholder;

  /// Ошибка.
  final Widget Function(BuildContext, String, Object)? errorWidget;

  /// Fit.
  final BoxFit? fit;

  /// Ширина.
  final double? width;

  /// Высота.
  final double? height;

  /// Выравнивание.
  final Alignment alignment;

  /// Fade in.
  final Duration fadeInDuration;

  /// Fade out.
  final Duration fadeOutDuration;

  /// memCacheWidth.
  final int? memCacheWidth;

  /// memCacheHeight.
  final int? memCacheHeight;

  /// filterQuality.
  final FilterQuality filterQuality;

  /// maxWidthDiskCache.
  final int? maxWidthDiskCache;

  /// maxHeightDiskCache.
  final int? maxHeightDiskCache;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      cacheManager: AppCacheManager.instance,
      placeholder: placeholder,
      errorWidget: errorWidget,
      fit: fit,
      width: width,
      height: height,
      alignment: alignment,
      fadeInDuration: fadeInDuration,
      fadeOutDuration: fadeOutDuration,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      filterQuality: filterQuality,
      maxWidthDiskCache: maxWidthDiskCache,
      maxHeightDiskCache: maxHeightDiskCache,
    );
  }
}

/// SSOT-обёртка [CachedNetworkImageProvider] через [AppCacheManager.instance].
class AppCachedImageProvider extends CachedNetworkImageProvider {
  /// Создаёт провайдер с единым кэш-менеджером (лимит 200 файлов / 14 дней).
  AppCachedImageProvider(
    super.url, {
    super.maxHeight,
    super.maxWidth,
    super.scale,
    super.errorListener,
    super.headers,
    super.cacheKey,
    super.imageRenderMethodForWeb,
  }) : super(cacheManager: AppCacheManager.instance);
}
