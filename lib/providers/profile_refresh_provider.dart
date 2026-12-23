// lib/providers/profile_refresh_provider.dart
import 'package:material_ui/material_ui.dart';

/// Сигнальная шина: любой экран может попросить ProfileScreen
/// перезагрузить статистику (для активации карты, pull-to-refresh и т.п.).
class ProfileRefreshProvider extends ChangeNotifier {
  int _tick = 0;

  /// Тик запроса обновления.
  int get tick => _tick;

  /// Запрашивает обновление профиля (notifyListeners).
  void requestRefresh() {
    _tick++;
    notifyListeners();
  }
}
