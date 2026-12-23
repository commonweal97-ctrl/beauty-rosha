// lib/widgets/pickup/pickup_city_info_bar.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:material_ui/material_ui.dart';

/// 18d-3b: верхняя инфо-панель карты — город, «Бесплатно / Бесплатно от N»,
/// тап → выбор города. 1:1 из `_buildMapView` (L1020–1104).
///
/// Возвращает `Positioned.fill` + `Stack` (как `PickupMapControls`),
/// вставляется одним child во внешний `Stack`.
class PickupCityInfoBar extends StatelessWidget {
  /// Создаёт инфо-панель города.
  const PickupCityInfoBar({
    required this.city,
    required this.isFree,
    required this.freeThreshold,
    required this.onOpenCityPicker,
    super.key,
  });

  /// Название города (из `CityProvider.city`).
  final String city;

  /// Бесплатная доставка уже достигнута.
  final bool isFree;

  /// Порог бесплатной доставки (₽).
  final double freeThreshold;

  /// Тап по панели — открыть выбор города.
  final VoidCallback onOpenCityPicker;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned(
            top: 16,
            left: 16,
            child: GestureDetector(
              onTap: onOpenCityPicker,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.colors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: context.colors.brand,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 6),
                    RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: 13,
                          color: context.colors.textPrimary,
                        ),
                        children: [
                          TextSpan(
                            text: 'г. $city\n',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (isFree)
                            TextSpan(
                              text: 'Бесплатно',
                              style: TextStyle(
                                fontSize: 10,
                                color: context.colors.textMuted,
                              ),
                            )
                          else ...[
                            TextSpan(
                              text: 'Бесплатно от ',
                              style: TextStyle(
                                fontSize: 10,
                                color: context.colors.textMuted,
                              ),
                            ),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: context.formatPrice(
                                freeThreshold,
                                fontSize: 10,
                                color: context.colors.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: context.colors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
