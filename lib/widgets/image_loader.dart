// lib/widgets/image_loader.dart
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
// Единый источник скеллетонов (SkeletonBox)
import 'package:beauty_rosha/widgets/skeletons/skeleton_box.dart';
import 'package:material_ui/material_ui.dart';

export 'skeletons/skeleton_box.dart'; // транзитивный экспорт для mobile_menu/order_preview и др.

/// Универсальный загрузчик изображений со скелетоном и фолбэком.

class ImageLoader extends StatefulWidget {
  /// Создаёт [ImageLoader].
  const ImageLoader({
    super.key,
    this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = 0,
    this.fit = BoxFit.cover,
    this.showSkeleton = true,
    this.customSkeleton,
    this.errorIcon = Icons.image,
    this.errorIconSize = 24,
    this.errorIconColor,
    this.priority = 50,
  });

  /// URL изображения (может быть null или пустым).
  final String? imageUrl;

  /// Ширина изображения.
  final double? width;

  /// Высота изображения.
  final double? height;

  /// Радиус скругления углов.
  final double borderRadius;

  /// Подгонка изображения.
  final BoxFit fit;

  /// Показывать ли скелетон при загрузке.
  final bool showSkeleton;

  /// Кастомный виджет скелетона (если нужен свой).
  final Widget? customSkeleton;

  /// Иконка при ошибке загрузки.
  final IconData errorIcon;

  /// Размер иконки при ошибке.
  final double errorIconSize;

  /// Цвет иконки при ошибке.
  final Color? errorIconColor;

  /// Приоритет загрузки (0 — высокий, 100 — низкий).
  final int priority;

  @override
  State<ImageLoader> createState() => _ImageLoaderState();
}

class _ImageLoaderState extends State<ImageLoader> {
  bool _hasError = false;
  String? _cachedUrl;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(ImageLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    if (widget.imageUrl == null || widget.imageUrl!.isEmpty) {
      setState(() => _hasError = true);
      return;
    }

    setState(() => _hasError = false);

    final url = CdnService.imageUrl(widget.imageUrl);
    try {
      await SmartImageLoader().load(url, priority: widget.priority);
      if (mounted) {
        setState(() => _cachedUrl = url);
      }
    } on Exception catch (_) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (_hasError) {
      return _buildErrorPlaceholder();
    }

    if (_cachedUrl != null) {
      return AppCachedImage(
        imageUrl: _cachedUrl!,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        placeholder: (_, _) => const SizedBox.shrink(),
        errorWidget: (_, _, _) => _buildErrorPlaceholder(),
        fadeInDuration: const Duration(milliseconds: 150),
      );
    }

    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    if (widget.showSkeleton) {
      return widget.customSkeleton ??
          SkeletonBox(
            height: widget.height ?? double.infinity,
            width: widget.width,
            borderRadius: widget.borderRadius,
          );
    }
    return ColoredBox(
      color: context.colors.surfaceAlt,
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.colors.brand.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorPlaceholder() {
    return Container(
      width: widget.width,
      height: widget.height,
      color: context.colors.surfaceAlt,
      child: Center(
        child: Icon(
          widget.errorIcon,
          size: widget.errorIconSize,
          color: widget.errorIconColor ?? context.colors.border,
        ),
      ),
    );
  }
}
