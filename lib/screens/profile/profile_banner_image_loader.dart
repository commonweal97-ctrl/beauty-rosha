// lib/screens/profile/profile_banner_image_loader.dart
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:material_ui/material_ui.dart';

const _logTag = 'ProfileScreen';

/// Предзагрузчик картинки баннера профиля с таймаутом.
class ProfileBannerImageLoader {
  ImageStreamListener? _listener;
  ImageStream? _stream;
  bool _loading = false;
  bool _ready = false;

  /// Начинает предзагрузку [url] и сообщает о смене состояния.
  void preload(
    String? url, {
    required bool Function() isMounted,
    required void Function({bool? ready, bool? loading}) onStateChanged,
  }) {
    dispose();

    if (url == null || url.isEmpty) {
      _loading = false;
      _ready = false;
      if (isMounted()) onStateChanged(loading: false);
      return;
    }

    _loading = true;
    _ready = false;

    final provider = AppCachedImageProvider(url);
    final stream = provider.resolve(ImageConfiguration.empty);
    _stream = stream;

    final listener = ImageStreamListener(
      (info, sync) {
        _ready = true;
        _loading = false;
        if (isMounted()) onStateChanged(ready: true, loading: false);
        dispose();
      },
      onError: (error, st) {
        AppLogger.warning(_logTag, 'banner image load failed', error);
        _ready = false;
        _loading = false;
        if (isMounted()) onStateChanged(ready: false, loading: false);
        dispose();
      },
    );
    _listener = listener;
    stream.addListener(listener);

    Future<void>.delayed(const Duration(seconds: 5), () {
      if (isMounted() && _loading && !_ready) {
        _loading = false;
        _ready = false;
        onStateChanged(ready: false, loading: false);
        dispose();
      }
    });
  }

  /// Снимает слушатель текущей загрузки.
  void dispose() {
    if (_listener != null && _stream != null) {
      _stream!.removeListener(_listener!);
      _listener = null;
      _stream = null;
    }
  }
}
