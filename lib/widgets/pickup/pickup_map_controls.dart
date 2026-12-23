// lib/widgets/pickup/pickup_map_controls.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/pickup/pickup_zoom_btn.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// 18d-3a: zoom (+/−) + кнопка «моё местоположение» поверх карты.
/// 1:1 из `_buildMapView` (L1221–1294).
///
/// Возвращает `Positioned.fill` + собственный `Stack` — вставляется
/// как один child во внешний `Stack` (`_buildMapView`).
class PickupMapControls extends StatelessWidget {
  /// Создаёт контролы карты.
  const PickupMapControls({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onLocate,
    required this.isLocating,
    super.key,
  });

  /// Приблизить карту на 1 уровень.
  final VoidCallback onZoomIn;

  /// Отдалить карту на 1 уровень.
  final VoidCallback onZoomOut;

  /// Перейти к «моё местоположение».
  final VoidCallback onLocate;

  /// Идёт запрос геолокации — показать спиннер вместо иконки.
  final bool isLocating;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned(
            right: 16,
            top: 100,
            child: Container(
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
              child: Column(
                children: [
                  PickupZoomBtn(Icons.add, onZoomIn),
                  Container(height: 1, color: context.colors.border),
                  PickupZoomBtn(Icons.remove, onZoomOut),
                ],
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 80,
            child: GestureDetector(
              onTap: isLocating ? null : onLocate,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.colors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Center(
                  child: isLocating
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.colors.brand,
                          ),
                        )
                      : SvgPicture.asset(
                          'assets/icons/cursor-svgrepo-com.svg',
                          width: 22,
                          height: 22,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
