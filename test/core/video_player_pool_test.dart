import 'dart:async';

import 'package:beauty_rosha/core/video_player_pool.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// Fake VideoPlayerPlatform — без платформенного канала (unit-тест).
class _FakeVideoPlayerPlatform extends VideoPlayerPlatform {
  int _nextId = 1;

  @override
  Future<void> init() async {}

  @override
  Future<int?> create(DataSource dataSource) async {
    return _nextId++;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int textureId) {
    return Stream<VideoEvent>.value(
      VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(seconds: 1),
        size: const Size(100, 100),
      ),
    );
  }

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Future<void> setLooping(int textureId, bool looping) async {}

  @override
  Future<void> setVolume(int textureId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int textureId, double speed) async {}

  @override
  Future<void> play(int textureId) async {}

  @override
  Future<void> pause(int textureId) async {}

  @override
  Future<void> dispose(int textureId) async {}

  @override
  Future<void> seekTo(int textureId, Duration position) async {}

  @override
  Future<Duration> getPosition(int textureId) async => Duration.zero;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    VideoPlayerPlatform.instance = _FakeVideoPlayerPlatform();
  });

  test('VideoPlayerPool: maxSize=2, preload не play, release', () async {
    final pool = VideoPlayerPool();
    expect(VideoPlayerPool.maxSize, 2);

    final k1 = GlobalKey();
    final k2 = GlobalKey();
    final k3 = GlobalKey();

    await pool.acquire(k1, 'https://example.com/1.mp4', preload: true);
    await pool.acquire(k2, 'https://example.com/2.mp4', preload: true);
    expect(pool.size, 2);
    expect(pool.isPlaying(k1), isFalse, reason: 'preload не play');

    // 3-й — evict (max 2)
    await pool.acquire(k3, 'https://example.com/3.mp4', preload: true);
    expect(pool.size <= 2, isTrue, reason: 'maxSize=2');

    await pool.release(k1);
    await pool.release(k2);
    await pool.release(k3);
    await pool.disposeAll();
    expect(pool.size, 0);
  });
}
