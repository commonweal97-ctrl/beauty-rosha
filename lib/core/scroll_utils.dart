// lib/core/scroll_utils.dart
//
// Общие утилиты прокрутки (catalog/search).

import 'package:material_ui/material_ui.dart';

/// Прокручивает [controller] к началу (0) после текущего кадра.
///
/// Безопасно: если у контроллера нет клиентов (виджет ещё не привязан) —
/// ничего не делает.
void scrollToTop(ScrollController controller) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (controller.hasClients) {
      controller.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  });
}
