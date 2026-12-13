// lib/widgets/smart_image.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Безопасный toInt — null для null/Infinity/NaN.
int? _safeToInt(double? value) {
  if (value == null || !value.isFinite) return null;
  return value.toInt();
}

/// Умное изображение: кэш, CDN, placeholder, приоритет.
class SmartImage extends StatefulWidget {
  /// Создаёт изображение.
  const SmartImage({
    required this.imageUrl,
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.priority = 50,
    this.borderRadius = 0,
    this.placeholder,
    this.errorWidget,
  });

  /// URL.
  final String imageUrl;

  /// Ширина.
  final double? width;

  /// Высота.
  final double? height;

  /// Вписывание.
  final BoxFit fit;

  /// Приоритет загрузки.
  final int priority;

  /// Радиус скругления.
  final double borderRadius;

  /// Placeholder.
  final Widget? placeholder;

  /// Виджет ошибки.
  final Widget? errorWidget;

  @override
  State<SmartImage> createState() => _SmartImageState();
}

class _SmartImageState extends State<SmartImage> {
  bool _hasError = false;
  String? _cachedUrl;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(SmartImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    setState(() {
      _hasError = false;
    });

    final url = CdnService.imageUrl(widget.imageUrl);

    try {
      await SmartImageLoader().load(url, priority: widget.priority);

      if (mounted) {
        setState(() {
          _cachedUrl = url;
        });
      }
    } on Exception catch (_) {
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_hasError) {
      return widget.errorWidget ?? _buildDefaultError();
    }

    if (_cachedUrl != null) {
      // Учитываем DPR экрана: memCacheWidth/Height должны быть
      // в физических пикселях, иначе картинка будет мутной.
      final dpr = MediaQuery.of(context).devicePixelRatio;
      final physicalW = widget.width != null
          ? _safeToInt(widget.width! * dpr)
          : null;
      final physicalH = widget.height != null
          ? _safeToInt(widget.height! * dpr)
          : null;

      return CachedNetworkImage(
        imageUrl: _cachedUrl!,
        width: widget.width,
        height: widget.height,
        memCacheWidth: physicalW,
        memCacheHeight: physicalH,
        fit: widget.fit,
        filterQuality: FilterQuality.high,
        placeholder: (context, url) => widget.placeholder ?? _buildShimmer(),
        errorWidget: (context, url, error) =>
            widget.errorWidget ?? _buildDefaultError(),
        fadeInDuration: const Duration(milliseconds: 300),
        fadeOutDuration: const Duration(milliseconds: 200),
      );
    }

    return widget.placeholder ?? _buildShimmer();
  }

  Widget _buildShimmer() {
    return Container(
      width: widget.width,
      height: widget.height,
      color: context.colors.surfaceAlt,
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.colors.brand,
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultError() {
    return Container(
      width: widget.width,
      height: widget.height,
      color: context.colors.surfaceAlt,
      child: Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: context.colors.textDisabled,
          size: 32,
        ),
      ),
    );
  }
}
