import 'package:beauty_rosha/core/video_focus_controller.dart';
import 'package:flutter/widgets.dart';

/// InheritedNotifier-скоуп глобального VideoFocusController.
class VideoFocusScope extends InheritedNotifier<VideoFocusController> {
  /// Создаёт скоуп.
  const VideoFocusScope({
    required VideoFocusController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  /// Доступ к контроллеру (или null, если вне скоупа).
  static VideoFocusController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<VideoFocusScope>()
        ?.notifier;
  }
}
