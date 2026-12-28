import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Результаты поиска города в CityPicker.
class CityPickerSearchResults extends StatelessWidget {
  /// Создаёт список результатов поиска.
  const CityPickerSearchResults({
    required this.colors,
    required this.safeBottom,
    required this.isSearching,
    required this.results,
    required this.onSelectCity,
    super.key,
  });

  /// Цвета приложения.
  final AppColors colors;

  /// Нижний отступ (safe area).
  final double safeBottom;

  /// Идёт ли поиск.
  final bool isSearching;

  /// Найденные города.
  final List<Map<String, dynamic>> results;

  /// Выбирает город (город, страна, регион).
  final void Function(String city, String country, String region) onSelectCity;

  @override
  Widget build(BuildContext context) {
    if (isSearching) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 28, 16, 28 + safeBottom),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              color: colors.brand,
              strokeWidth: 2.2,
            ),
          ),
        ),
      );
    }

    if (results.isEmpty) {
      return Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 28 + safeBottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.brandLight,
              ),
              child: Icon(
                Icons.location_off_outlined,
                size: 22,
                color: colors.brand,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Город не найден',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Проверьте написание или выберите из популярных',
              style: TextStyle(color: colors.textMuted, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: EdgeInsets.fromLTRB(16, 2, 16, 18 + safeBottom),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final result = results[index];
        final name = (result['name'] ?? '').toString();
        final country = (result['country'] ?? 'Россия').toString();
        final region = (result['region'] ?? '').toString();
        final subtitle = region.isNotEmpty ? '$region · $country' : country;
        // region пробрасывается в _selectCity ниже (для неоднозначных городов)

        return Material(
          color: colors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => onSelectCity(name, country, region),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textMuted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
