import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:material_ui/material_ui.dart';

/// Основное содержимое CityPicker: геолокация и популярные города.
class CityPickerDefaultContent extends StatelessWidget {
  /// Создаёт основное содержимое.
  const CityPickerDefaultContent({
    required this.colors,
    required this.currentCity,
    required this.safeBottom,
    required this.isDetectingLocation,
    required this.popularCities,
    required this.onDetectLocation,
    required this.onSelectCity,
    super.key,
    this.locationError,
  });

  /// Цвета приложения.
  final AppColors colors;

  /// Текущий выбранный город.
  final String currentCity;

  /// Нижний отступ (safe area).
  final double safeBottom;

  /// Идёт ли определение местоположения.
  final bool isDetectingLocation;

  /// Ошибка определения местоположения.
  final String? locationError;

  /// Список популярных городов.
  final List<Map<String, dynamic>> popularCities;

  /// Запускает определение местоположения.
  final VoidCallback onDetectLocation;

  /// Выбирает город.
  final void Function(String city, String country) onSelectCity;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 2, 16, 18 + safeBottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: colors.brandLight,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: isDetectingLocation ? null : onDetectLocation,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: colors.brand.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: isDetectingLocation
                          ? Padding(
                              padding: const EdgeInsets.all(7),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.brand,
                              ),
                            )
                          : Icon(
                              Icons.near_me_rounded,
                              size: 17,
                              color: colors.brand,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isDetectingLocation
                                ? 'Определяем ваш город...'
                                : 'Определить моё местоположение',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colors.brand,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Text(
                            'Сейчас выбран: $currentCity',
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: colors.brand.withValues(alpha: 0.75),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (locationError != null) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                locationError!,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            'Популярные города',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.textSecondary,
              letterSpacing: -0.1,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: popularCities.map((item) {
              final cityName = asString(item['city']) ?? '';
              final countryName = asString(item['country']) ?? 'Россия';
              final isSelected =
                  cityName.toLowerCase() == currentCity.toLowerCase();

              return Material(
                color: isSelected ? colors.brandLight : colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => onSelectCity(cityName, countryName),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? colors.brand.withValues(alpha: 0.45)
                            : colors.border.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSelected) ...[
                          Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: colors.brand,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          cityName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? colors.brand
                                : colors.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
