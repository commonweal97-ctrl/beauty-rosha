// lib/widgets/pickup/pickup_provider_filter.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/pickup_provider_meta.dart';
import 'package:material_ui/material_ui.dart';

/// Фильтр ПВЗ по провайдерам (chips, 1:1 из pickup_map_screen._buildMapView).
class PickupProviderFilter extends StatelessWidget {
  /// Создаёт фильтр.
  const PickupProviderFilter({
    required this.activeProviders,
    required this.daysLabelFor,
    required this.onToggle,
    super.key,
  });

  /// Активные провайдеры.
  final Set<String> activeProviders;

  /// Подпись срока доставки по провайдеру.
  final String Function(String provider) daysLabelFor;

  /// Переключить провайдера.
  final void Function(String provider) onToggle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: pickupProviderMeta.entries.map((e) {
          final provider = e.key;
          final meta = e.value;
          final isActive = activeProviders.contains(provider);
          final daysLabel = daysLabelFor(provider);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onToggle(provider),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? context.colors.surface
                      : context.colors.surface.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isActive ? meta.color : context.colors.border,
                    width: 2,
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (meta.logoAsset.isNotEmpty)
                      Image.asset(
                        meta.logoAsset,
                        width: 22,
                        height: 22,
                        errorBuilder: (_, _, _) =>
                            const SizedBox(width: 22, height: 22),
                      )
                    else
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: meta.color,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Center(
                          child: Text(
                            meta.name[0],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(width: 6),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meta.name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isActive
                                ? meta.color
                                : context.colors.textMuted,
                          ),
                        ),
                        if (daysLabel.isNotEmpty)
                          Text(
                            daysLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: isActive
                                  ? meta.color.withValues(alpha: 0.8)
                                  : context.colors.textDisabled,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
