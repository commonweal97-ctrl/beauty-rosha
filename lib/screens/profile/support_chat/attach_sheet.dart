import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Показывает шторку выбора источника фото для чата поддержки.
Future<void> showSupportAttachSheet({
  required BuildContext context,
  required bool hasCamera,
  required VoidCallback onCamera,
  required VoidCallback onGallery,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.colors.surface,
    useSafeArea: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Прикрепить фото',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            if (hasCamera)
              ListTile(
                leading: Icon(Icons.camera_alt, color: context.colors.brand),
                title: const Text('Сделать снимок'),
                onTap: () {
                  Navigator.pop(ctx);
                  onCamera();
                },
              ),
            ListTile(
              leading: Icon(Icons.photo_library, color: context.colors.brand),
              title: const Text('Выбрать из галереи'),
              onTap: () {
                Navigator.pop(ctx);
                onGallery();
              },
            ),
          ],
        ),
      ),
    ),
  );
}
