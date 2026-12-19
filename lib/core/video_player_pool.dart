import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// WB-way пул VideoPlayerController (max 2: active + preload).
/// SSOT: активный + предзагруженный (соседний ряд), остальные — dispose.
class VideoPlayerPool {
  /// Максимум контроллеров в пуле (active + preload).
  static const int maxSize = 2;

  final Map<GlobalKey, _PoolEntry> _pool = <GlobalKey, _PoolEntry>{};

  /// Текущий размер пула (для тестов).
  int get size => _pool.length;

  /// Есть ли ключ в пуле.
  bool contains(GlobalKey key) => _pool.containsKey(key);

  /// Контроллер из пула (для VideoPlayer в build).
  VideoPlayerController? controller(GlobalKey key) => _pool[key]?.controller;

  /// Инициализирован ли контроллер (для показа VideoPlayer).
  bool isInitialized(GlobalKey key) => _pool[key]?.initialized ?? false;

  /// Активный ли контроллер (play) — для тестов.
  bool isPlaying(GlobalKey key) => _pool[key]?.playing ?? false;

  /// Взять контроллер из пула (или создать). preload=true — не play.
  Future<VideoPlayerController?> acquire(
    GlobalKey key,
    String url, {
    bool preload = false,
  }) async {
    final existing = _pool[key];
    if (existing != null) {
      return existing.controller;
    }
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    final entry = _PoolEntry(controller: controller, url: url);
    _pool[key] = entry;

    // Evict лишние (не active/preload).
    if (_pool.length > maxSize) {
      _evictOldest();
    }

    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      entry.initialized = true;
      if (!preload) {
        await controller.play();
        entry.playing = true;
      }
    } on Exception catch (_) {
      _pool.remove(key);
      await controller.dispose();
      return null;
    }
    return controller;
  }

  /// Запустить play (active).
  Future<void> play(GlobalKey key) async {
    final e = _pool[key];
    if (e == null || !e.initialized) return;
    await e.controller.play();
    e.playing = true;
  }

  /// Пауза (не active, но в пуле).
  Future<void> pause(GlobalKey key) async {
    final e = _pool[key];
    if (e == null || !e.initialized) return;
    await e.controller.pause();
    e.playing = false;
  }

  /// Убрать из пула (dispose).
  Future<void> release(GlobalKey key) async {
    final e = _pool.remove(key);
    if (e == null) return;
    await e.controller.dispose();
  }

  /// Освободить всё (выход из приложения).
  Future<void> disposeAll() async {
    final entries = _pool.values.toList();
    _pool.clear();
    for (final e in entries) {
      await e.controller.dispose();
    }
  }

  void _evictOldest() {
    GlobalKey? victim;
    for (final entry in _pool.entries) {
      if (!entry.value.playing) {
        victim = entry.key;
        break;
      }
    }
    victim ??= _pool.keys.first;
    final e = _pool.remove(victim);
    if (e != null) {
      e.controller.dispose();
    }
  }
}

class _PoolEntry {
  _PoolEntry({required this.controller, required this.url});
  final VideoPlayerController controller;
  final String url;
  bool initialized = false;
  bool playing = false;
}
