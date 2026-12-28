// lib/screens/main_shell_city_hint.dart
import 'package:beauty_rosha/widgets/app_header.dart';
import 'package:beauty_rosha/widgets/common/cat_city_hint.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Подсветка блока города при первом заходе на «Главную».
/// Без флага — показываем каждый раз (для теста).
Future<void> maybeShowMainShellCityHint(
  BuildContext context, {
  required int currentIndex,
  int attempt = 0,
}) async {
  if (currentIndex != 0) return;
  if (attempt > 10) return;

  // Проверяем флаг — кошка уже показана?
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(CatCityHint.prefsKey) ?? false) return;

  Future<void>.delayed(const Duration(milliseconds: 700), () {
    if (!context.mounted) return;
    final rect = AppHeader.cityRect;
    if (rect == null ||
        rect == Rect.zero ||
        rect.width == 0 ||
        rect.height == 0) {
      maybeShowMainShellCityHint(
        context,
        currentIndex: currentIndex,
        attempt: attempt + 1,
      );
      return;
    }
    CatCityHint.maybeShow(context, cityRect: rect);
  });
}
