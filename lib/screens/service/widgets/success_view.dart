import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Экран успеха после отправки заявки.
class SuccessView extends StatelessWidget {
  /// Создаёт экран.
  const SuccessView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: context.colors.successBg,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.check,
                size: 40,
                color: context.colors.successText,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Заявка принята!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Мы свяжемся с вами в ближайшее время',
              style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
