import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Провайдер темы приложения.
/// Хранит выбор пользователя: system / light / dark.
class ThemeProvider extends ChangeNotifier {
  /// Создаёт [ThemeProvider] (загружает тему из prefs).
  ThemeProvider() {
    _load();
  }
  static const _key = 'theme_mode';

  ThemeMode _mode = ThemeMode.system;

  /// Текущий режим темы.
  ThemeMode get mode => _mode;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null) {
      _mode = _parse(saved);
      notifyListeners();
    }
  }

  /// Установить режим темы (с сохранением).
  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, _serialize(mode));
  }

  static ThemeMode _parse(String s) {
    switch (s) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static String _serialize(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
