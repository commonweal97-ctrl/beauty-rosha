// lib/widgets/common/brand_app_bar.dart
// SSOT: AppBar на brand-фоне — белые title/icon + белые иконки статус-бара.
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// AppBar на brand-фоне (белые title/icon/status bar).
AppBar brandAppBar({
  required BuildContext context,
  required Widget title,
  List<Widget>? actions,
}) {
  final colors = context.colors;
  return AppBar(
    title: title,
    backgroundColor: colors.brand,
    foregroundColor: colors.onBrand,
    iconTheme: IconThemeData(color: colors.onBrand),
    titleTextStyle: TextStyle(
      color: colors.onBrand,
      fontSize: 18,
      fontWeight: FontWeight.w700,
    ),
    actions: actions,
    systemOverlayStyle: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
}
