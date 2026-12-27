import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Баннер «Загрузка фото...» (идёт загрузка вложения).
class UploadBanner extends StatelessWidget {
  /// Создаёт баннер.
  const UploadBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: context.colors.surfaceAlt,
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.colors.brand,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Загрузка фото...',
            style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
