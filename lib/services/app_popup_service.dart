// lib/services/app_popup_service.dart
import 'package:beauty_rosha/screens/main_shell.dart' show MainShell;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/app_popup_banner.dart';
import 'package:beauty_rosha/widgets/app_popup_banner_sheet.dart';
import 'package:beauty_rosha/services/api_service.dart';

/// Сервис pop-up баннеров приложения.
///
/// API: GET /api/banners/app-popup → [{id, title, subtitle, image_url,
/// link_url, cta_text, sort_order, date_end}].
///
/// Логика «показать один, не повторять»:
///   • SharedPreferences `shown_popup_ids` — список id, которые уже показали.
///   • На старте выбираем первый баннер (по sort_order), которого нет в списке.
///   • Когда все показаны — сбрасываем список (начинаем заново) и берём первый.
class AppPopupService {
  static const _logTag = 'AppPopupService';
  static const _prefsKey = 'shown_popup_ids';

  /// Защита от двойного показа (initState + hot reload и т.п.).
  static bool _isShowing = false;

  /// Загружает все активные pop-up баннеры. При ошибке — пустой список.
  static Future<List<AppPopupBanner>> getAppPopupBanners() async {
    final result = await ApiService.get('/api/banners/app-popup');

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'getAppPopupBanners failed: ${result.errorOrNull?.message}',
      );
      return [];
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return [];

    final banners = data['banners'];
    if (banners is! List) return [];

    return banners
        .whereType<Map<String, dynamic>>()
        .map(AppPopupBanner.fromJson)
        .toList();
  }

  /// Выбирает следующий баннер для показа (первый, которого нет в shown).
  /// Если все показаны — сбрасывает список и возвращает первый.
  /// Если баннеров нет — null.
  static Future<AppPopupBanner?> pickNextToShow(
    List<AppPopupBanner> banners,
  ) async {
    if (banners.isEmpty) return null;

    final prefs = await SharedPreferences.getInstance();
    final shown = (prefs.getStringList(_prefsKey) ?? <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();

    // Первый баннер по sort_order, которого нет в shown
    final sorted = List<AppPopupBanner>.from(banners)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    for (final b in sorted) {
      if (!shown.contains(b.id)) return b;
    }

    // Все показаны — сбрасываем и берём первый
    await prefs.remove(_prefsKey);
    return sorted.first;
  }

  /// Отмечает баннер как показанный.
  static Future<void> markShown(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final shown = prefs.getStringList(_prefsKey) ?? <String>[];
    if (!shown.contains(id.toString())) {
      shown.add(id.toString());
      await prefs.setStringList(_prefsKey, shown);
    }
  }

  /// Полный цикл: загрузить → выбрать → показать bottom-sheet → отметить.
  /// Вызывать из [MainShell.initState] → [WidgetsBinding.addPostFrameCallback].
  static Future<void> showIfNeeded(BuildContext context) async {
    if (_isShowing || !context.mounted) return;
    _isShowing = true;
    try {
      final banners = await getAppPopupBanners();
      if (banners.isEmpty) return;

      final next = await pickNextToShow(banners);
      if (next == null || !context.mounted) return;

      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => AppPopupBannerSheet(banner: next),
      );

      await markShown(next.id);
    } catch (e, st) {
      AppLogger.error(_logTag, 'showIfNeeded failed: $e', st);
    } finally {
      _isShowing = false;
    }
  }
}
