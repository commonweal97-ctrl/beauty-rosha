import 'dart:async';

import 'package:beauty_rosha/core/video_focus_config.dart';
import 'package:beauty_rosha/core/video_player_pool.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Глобальный контроллер фокуса видео (SSOT, как web lazy-video.js pickBest).
/// Один на приложение. Карточки регистрируют GlobalKey; контроллер выбирает
/// фокусный ряд (ближайший к центру) и одно видео (ближайшее к центру).
class VideoFocusController extends ChangeNotifier {
  /// Пул VideoPlayerController (WB-way, max 2: active + preload).
  final VideoPlayerPool pool = VideoPlayerPool();

  final Map<GlobalKey, bool> _keys = <GlobalKey, bool>{};

  GlobalKey? _activeKey;
  GlobalKey? _preloadKey;
  bool _recomputeScheduled = false;
  DateTime? _lastPlayAt;
  Timer? _scrollTimer;

  /// Активный ключ (кто играет) — null, если никого.
  GlobalKey? get activeKey => _activeKey;

  /// Ключ предзагрузки (соседний ряд, WB-way).
  GlobalKey? get preloadKey => _preloadKey;

  /// Регистрирует карточку (initState/didChangeDependencies).
  void register(GlobalKey key, {bool hasVideo = false}) {
    _keys[key] = hasVideo;
  }

  /// Снимает регистрацию (dispose).
  /// ВАЖНО: не notifyListeners синхронно (dispose → locked tree).
  /// Сброс локально + отложенный recompute в следующем кадре.
  void unregister(GlobalKey key) {
    _keys.remove(key);
    if (_activeKey == key) {
      _activeKey = null;
    }
    if (_preloadKey == key) {
      _preloadKey = null;
    }
    _scheduleRecompute();
  }

  /// Отложенный recompute (после разблокировки tree).
  void _scheduleRecompute() {
    if (_recomputeScheduled) return;
    _recomputeScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _recomputeScheduled = false;
      recompute();
    });
  }

  /// Вызывается из глобального NotificationListener (throttle 100ms).
  void onScroll() {
    _scrollTimer?.cancel();
    _scrollTimer = Timer(const Duration(milliseconds: 100), recompute);
  }

  /// Пересчёт фокуса: ряды по top, фокусный ряд — ближайший к центру,
  /// одно видео — ближайшее к центру ряда.
  void recompute() {
    final media = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
    if (media == null) return;
    final screenH = media.physicalSize.height / media.devicePixelRatio;
    final centerY = screenH / 2;

    final entries = <_FocusEntry>[];
    for (final entry in _keys.entries) {
      final key = entry.key;
      final hasVideo = entry.value;
      final ctx = key.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final topLeft = box.localToGlobal(Offset.zero);
      final h = box.size.height;
      if (h <= 0) continue;
      // Видимость: доля карточки в viewport (web VISIBLE_THRESHOLD: 0.6).
      final top = topLeft.dy;
      final bottom = top + h;
      final visibleTop = top < 0 ? 0.0 : top;
      final visibleBottom = bottom > screenH ? screenH : bottom;
      final visibleH = visibleBottom - visibleTop;
      final visibleFraction = visibleH <= 0 ? 0.0 : visibleH / h;
      if (visibleFraction < VideoFocusConfig.visibleThreshold) continue;
      entries.add(
        _FocusEntry(key, top, h, hasVideo: hasVideo, left: topLeft.dx),
      );
    }
    if (entries.isEmpty) {
      if (_activeKey != null) {
        _activeKey = null;
        notifyListeners();
      }
      return;
    }

    // Ряды: кластеризация по top (ROW_TOLERANCE).
    final rows = <List<_FocusEntry>>[];
    for (final e in entries) {
      List<_FocusEntry>? row;
      for (final r in rows) {
        if ((r.first.top - e.top).abs() < VideoFocusConfig.rowTolerance) {
          row = r;
          break;
        }
      }
      if (row == null) {
        rows.add(<_FocusEntry>[e]);
      } else {
        row.add(e);
      }
    }

    // Фокусный ряд: mid (top + h/2) ближе к centerY.
    var bestRow = rows.first;
    var bestDist = double.infinity;
    for (final r in rows) {
      final mid = r.first.top + r.first.height / 2;
      final d = (mid - centerY).abs();
      if (d < bestDist) {
        bestDist = d;
        bestRow = r;
      }
    }

    // Одно видео в фокусном ряду: только hasVideo, ближайшее к центру по X.
    final videoEntries = bestRow.where((e) => e.hasVideo).toList();
    if (videoEntries.isEmpty) {
      if (_activeKey != null) {
        _activeKey = null;
        notifyListeners();
      }
      return;
    }
    final screenW = media.physicalSize.width / media.devicePixelRatio;
    final centerX = screenW / 2;
    videoEntries.sort((a, b) {
      final da = (a.left + 0 - centerX).abs();
      final db = (b.left + 0 - centerX).abs();
      return da.compareTo(db);
    });
    final best = videoEntries.first;

    // Preload: соседний ряд (ближайший к центру после bestRow), видео по X.
    GlobalKey? preload;
    final sortedRows = rows.toList()
      ..sort((a, b) {
        final ma = (a.first.top + a.first.height / 2 - centerY).abs();
        final mb = (b.first.top + b.first.height / 2 - centerY).abs();
        return ma.compareTo(mb);
      });
    for (final r in sortedRows) {
      if (identical(r, bestRow)) continue;
      final vids = r.where((e) => e.hasVideo).toList();
      if (vids.isEmpty) continue;
      vids.sort((a, b) {
        final da = (a.left - centerX).abs();
        final db = (b.left - centerX).abs();
        return da.compareTo(db);
      });
      preload = vids.first.key;
      break;
    }

    final changed = _activeKey != best.key || _preloadKey != preload;
    _activeKey = best.key;
    _preloadKey = preload;
    if (changed) {
      notifyListeners();
    }
  }

  /// Кулдаун: можно ли play() (от lastPlayAt).
  bool canPlay() {
    final last = _lastPlayAt;
    if (last == null) return true;
    return DateTime.now().difference(last).inMilliseconds >=
        VideoFocusConfig.cooldownMs;
  }

  /// Отметить play() (для кулдауна).
  void markPlayed() {
    _lastPlayAt = DateTime.now();
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    pool.disposeAll();
    super.dispose();
  }
}

class _FocusEntry {
  _FocusEntry(
    this.key,
    this.top,
    this.height, {
    required this.hasVideo,
    required this.left,
  });
  final GlobalKey key;
  final double top;
  final double height;
  final bool hasVideo;
  final double left;
}
