import 'package:material_ui/material_ui.dart';

/// Единая палитра приложения.
/// Использование: context.colors.brand
class AppColors extends ThemeExtension<AppColors> {
  /// Создаёт палитру.
  const AppColors({
    required this.brand,
    required this.brandLight,
    required this.brandDark,
    required this.onBrand,
    required this.onWhite,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textDisabled,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.border,
    required this.link,
    required this.success,
    required this.successBg,
    required this.successText,
    required this.error,
    required this.errorBg,
    required this.errorText,
    required this.warning,
    required this.warningBg,
    required this.warningText,
    required this.infoBg,
    required this.infoText,
  });

  /// Брендовый цвет (основной).
  final Color brand;

  /// Брендовый светлый.
  final Color brandLight;

  /// Брендовый тёмный.
  final Color brandDark;

  /// Текст/иконки на брендовых заливках и градиентах.
  final Color onBrand;

  /// Текст/иконки на намеренно белых поверхностях (QR, белые плашки).
  final Color onWhite;

  // Текст
  /// Основной текст.
  final Color textPrimary;

  /// Вторичный текст.
  final Color textSecondary;

  /// Приглушённый текст.
  final Color textMuted;

  /// Отключённый текст.
  final Color textDisabled;

  // Фон
  /// Фон.
  final Color background;

  /// Поверхность (карточки).
  final Color surface;

  /// Альтернативная поверхность.
  final Color surfaceAlt;

  /// Инверсная поверхность (снекбары, undo-toast).
  final Color inverseSurface;

  /// Текст/иконки на [inverseSurface].
  final Color onInverseSurface;

  /// Границы.
  final Color border;

  /// Ссылки.
  final Color link;

  // Статусы
  /// Успех (акцент).
  final Color success;

  /// Фон успешного статуса/бейджа.
  final Color successBg;

  /// Текст/иконки на [successBg].
  final Color successText;

  /// Ошибка (акцент).
  final Color error;

  /// Фон ошибки/баннера.
  final Color errorBg;

  /// Текст/иконки на [errorBg].
  final Color errorText;

  /// Предупреждение (акцент).
  final Color warning;

  /// Фон предупреждения/бейджа.
  final Color warningBg;

  /// Текст/иконки на [warningBg].
  final Color warningText;

  /// Фон информационного статуса/бейджа.
  final Color infoBg;

  /// Текст/иконки на [infoBg].
  final Color infoText;

  /// Светлая тема.
  static const light = AppColors(
    brand: Color(0xFFDD1847),
    brandLight: Color(0xFFFDF2F5),
    brandDark: Color(0xFFB01038),
    onBrand: Color(0xFFFFFFFF),
    onWhite: Color(0xFF1A1A1A),
    textPrimary: Color(0xFF1A1A1A),
    textSecondary: Color(0xFF666666),
    textMuted: Color(0xFF999999),
    textDisabled: Color(0xFFCCCCCC),
    background: Color(0xFFF5F5F5),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF8F9FA),
    inverseSurface: Color(0xFF1A1A1A),
    onInverseSurface: Color(0xFFFFFFFF),
    border: Color(0xFFE0E0E0),
    link: Color(0xFF1D4ED8),
    success: Color(0xFF4CAF50),
    successBg: Color(0xFFE8F5E9),
    successText: Color(0xFF2E7D32),
    error: Color(0xFFFF2E6E),
    errorBg: Color(0xFFFEF2F2),
    errorText: Color(0xFFC62828),
    warning: Color(0xFFFF9800),
    warningBg: Color(0xFFFFF3CD),
    warningText: Color(0xFF856404),
    infoBg: Color(0xFFDBEAFE),
    infoText: Color(0xFF1D4ED8),
  );

  /// Тёмная тема.
  static const dark = AppColors(
    brand: Color(0xFFDD1847),
    brandLight: Color(0xFF3A1A22),
    brandDark: Color(0xFFFF4D77),
    onBrand: Color(0xFFFFFFFF),
    onWhite: Color(0xFF1A1A1A),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFB0B0B0),
    textMuted: Color(0xFF808080),
    textDisabled: Color(0xFF555555),
    background: Color(0xFF121212),
    surface: Color(0xFF1E1E1E),
    surfaceAlt: Color(0xFF2A2A2A),
    inverseSurface: Color(0xFF2A2A2A),
    onInverseSurface: Color(0xFFFFFFFF),
    border: Color(0xFF333333),
    link: Color(0xFF60A5FA),
    success: Color(0xFF66BB6A),
    successBg: Color(0xFF17311B),
    successText: Color(0xFF81C784),
    error: Color(0xFFFF5252),
    errorBg: Color(0xFF3A1A1A),
    errorText: Color(0xFFFF8A80),
    warning: Color(0xFFFFB74D),
    warningBg: Color(0xFF3A2E12),
    warningText: Color(0xFFFFD180),
    infoBg: Color(0xFF16283D),
    infoText: Color(0xFF90CAF9),
  );

  @override
  AppColors copyWith({
    Color? brand,
    Color? brandLight,
    Color? brandDark,
    Color? onBrand,
    Color? onWhite,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textDisabled,
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? inverseSurface,
    Color? onInverseSurface,
    Color? border,
    Color? link,
    Color? success,
    Color? successBg,
    Color? successText,
    Color? error,
    Color? errorBg,
    Color? errorText,
    Color? warning,
    Color? warningBg,
    Color? warningText,
    Color? infoBg,
    Color? infoText,
  }) {
    return AppColors(
      brand: brand ?? this.brand,
      brandLight: brandLight ?? this.brandLight,
      brandDark: brandDark ?? this.brandDark,
      onBrand: onBrand ?? this.onBrand,
      onWhite: onWhite ?? this.onWhite,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textDisabled: textDisabled ?? this.textDisabled,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      inverseSurface: inverseSurface ?? this.inverseSurface,
      onInverseSurface: onInverseSurface ?? this.onInverseSurface,
      border: border ?? this.border,
      link: link ?? this.link,
      success: success ?? this.success,
      successBg: successBg ?? this.successBg,
      successText: successText ?? this.successText,
      error: error ?? this.error,
      errorBg: errorBg ?? this.errorBg,
      errorText: errorText ?? this.errorText,
      warning: warning ?? this.warning,
      warningBg: warningBg ?? this.warningBg,
      warningText: warningText ?? this.warningText,
      infoBg: infoBg ?? this.infoBg,
      infoText: infoText ?? this.infoText,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      brand: Color.lerp(brand, other.brand, t)!,
      brandLight: Color.lerp(brandLight, other.brandLight, t)!,
      brandDark: Color.lerp(brandDark, other.brandDark, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      onWhite: Color.lerp(onWhite, other.onWhite, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      inverseSurface: Color.lerp(inverseSurface, other.inverseSurface, t)!,
      onInverseSurface: Color.lerp(
        onInverseSurface,
        other.onInverseSurface,
        t,
      )!,
      border: Color.lerp(border, other.border, t)!,
      link: Color.lerp(link, other.link, t)!,
      success: Color.lerp(success, other.success, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorBg: Color.lerp(errorBg, other.errorBg, t)!,
      errorText: Color.lerp(errorText, other.errorText, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoText: Color.lerp(infoText, other.infoText, t)!,
    );
  }
}

/// Удобный доступ: context.colors.brand
extension AppColorsContext on BuildContext {
  /// Доступ к палитре из [BuildContext] (`context.colors`).
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
