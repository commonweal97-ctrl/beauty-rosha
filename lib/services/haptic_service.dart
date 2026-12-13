// lib/services/haptic_service.dart
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Тактильная отдача (light/medium/heavy/selection), безопасно в try/catch.
class HapticService {
  static bool _enabled = true;
  static bool _loaded = false;

  /// Инициализация (проверка поддержки платформы).
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool('vibration_enabled') ?? true;
    _loaded = true;
  }

  /// Лёгкий тактильный отклик.
  static Future<void> light() async {
    if (!_loaded) await init();
    if (_enabled) {
      try {
        unawaited(HapticFeedback.lightImpact());
      } on Exception catch (_) {}
    }
  }

  /// Средний тактильный отклик.
  static Future<void> medium() async {
    if (!_loaded) await init();
    if (_enabled) {
      try {
        unawaited(HapticFeedback.mediumImpact());
      } on Exception catch (_) {}
    }
  }

  /// Сильный тактильный отклик (кнопки действий).
  static Future<void> heavy() async {
    if (!_loaded) await init();
    if (_enabled) {
      try {
        unawaited(HapticFeedback.heavyImpact());
      } on Exception catch (_) {}
    }
  }

  /// Отклик выбора (переключатели/пикеры).
  static Future<void> selection() async {
    if (!_loaded) await init();
    if (_enabled) {
      try {
        unawaited(HapticFeedback.selectionClick());
      } on Exception catch (_) {}
    }
  }

  /// Обновить настройку (вызвать при изменении тумблера)
  // API-контракт: setEnabled не сеттер (статик)
  // ignore: use_setters_to_change_properties
  static void setEnabled({required bool value}) {
    _enabled = value;
  }
}
