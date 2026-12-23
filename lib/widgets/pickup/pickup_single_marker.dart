// lib/widgets/pickup/pickup_single_marker.dart
import 'package:beauty_rosha/models/pickup_provider_meta.dart';
import 'package:material_ui/material_ui.dart';

/// Маркер одиночной точки ПВЗ (1:1 из pickup_map_screen._buildSingleMarker).
class PickupSingleMarker extends StatelessWidget {
  /// Создаёт маркер.
  const PickupSingleMarker({required this.meta, super.key});

  /// Метаданные провайдера.
  final ProviderMeta meta;

  @override
  Widget build(BuildContext context) {
    if (meta.logoAsset.isEmpty) {
      return _fallback();
    }
    return Image.asset(
      meta.logoAsset,
      width: 44,
      height: 44,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }

  Widget _fallback() {
    return Container(
      decoration: BoxDecoration(
        color: meta.color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4),
        ],
      ),
      child: Center(
        child: Text(
          meta.name[0],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
