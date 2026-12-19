/// SSOT-константы поведения видео в карточках (как web lazy-video.js BEHAVIOR).
class VideoFocusConfig {
  /// Создаёт конфиг (не используется — только статические поля).
  const VideoFocusConfig._();

  /// Минимальная видимая доля карточки (web VISIBLE_THRESHOLD: 0.6).
  static const double visibleThreshold = 0.6;

  /// Кулдаун между play() (web COOLDOWN_MS: 500).
  static const int cooldownMs = 500;

  /// Допуск кластеризации карточек в ряд, px (web ROW_TOLERANCE: 50).
  static const double rowTolerance = 50;
}
