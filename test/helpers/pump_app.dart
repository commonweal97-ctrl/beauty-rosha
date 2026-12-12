import 'package:flutter/material.dart';

import 'package:beauty_rosha/core/app_colors.dart';

/// Прод-тема приложения (ThemeExtension AppColors) — как в main.dart.
/// Виджеты читают context.colors.* через Theme.of(context).extension-AppColors-!,
/// без этой темы — Null check operator used on a null value (skeleton_box.dart:60).
ThemeData testTheme({AppColors colors = AppColors.light}) {
  return ThemeData(
    useMaterial3: true,
    extensions: <ThemeExtension<dynamic>>[colors],
  );
}

/// Обёртка как прод: MaterialApp + AppColors-тема + Scaffold.
/// Использование: await tester.pumpWidget(pumpApp(const MyWidget()));
Widget pumpApp(Widget child, {AppColors colors = AppColors.light}) {
  return MaterialApp(
    theme: testTheme(colors: colors),
    home: Scaffold(body: child),
  );
}
