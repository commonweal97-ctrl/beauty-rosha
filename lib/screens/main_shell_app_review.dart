// lib/screens/main_shell_app_review.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/services/app_review_service.dart';
import 'package:material_ui/material_ui.dart';

/// Проверка — пора ли запросить оценку приложения.
/// Показываем пре-попап: «Нравится / Не нравится».
Future<void> maybeRequestMainShellReview(BuildContext context) async {
  if (!context.mounted) return;
  final shouldShow = await AppReviewService.shouldShowNow();
  if (!shouldShow || !context.mounted) return;

  // Небольшая задержка, чтобы UI прогрузился
  await Future<void>.delayed(const Duration(seconds: 2));
  if (!context.mounted) return;

  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => const _ReviewPromptSheet(),
  );

  if (result ?? false) {
    // «Оценить» → системный диалог App Store / Google Play
    final shown = await AppReviewService.showSystemReview();
    if (shown) {
      // Диалог показался — больше не показываем
      await AppReviewService.markAsCompleted();
    } else {
      // Диалог НЕ показался (Apple заблокировал) —
      // ставим только lastShown, попробуем через 90 дней
      await AppReviewService.markAsAskedOnly();
    }
  } else if (result == false) {
    // «Не сейчас» → ставим lastShown, попробуем через 90 дней
    await AppReviewService.markFeedbackShown();
  }
  // Если null (закрыл свайпом) — не отмечаем (попробуем в следующий раз)
}

class _ReviewPromptSheet extends StatelessWidget {
  const _ReviewPromptSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 12, 28, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 28),
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Эмодзи-звёзды
              const Text(
                '★★★★★',
                style: TextStyle(
                  fontSize: 36,
                  color: Color(0xFFFFB800),
                  letterSpacing: 4,
                  height: 1,
                ),
              ),
              const SizedBox(height: 20),
              // Заголовок
              Text(
                'Оцените Б•Рощу',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                  letterSpacing: -0.6,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              // Подзаголовок
              Text(
                'Это займёт 10 секунд и поможет нам стать лучше',
                style: TextStyle(
                  fontSize: 15,
                  color: context.colors.textSecondary,
                  height: 1.4,
                  letterSpacing: -0.1,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              // Кнопка «Оценить»
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.colors.brand,
                    foregroundColor: context.colors.onBrand,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Оценить',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Кнопка «Не сейчас»
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  minimumSize: const Size(double.infinity, 0),
                ),
                child: Text(
                  'Не сейчас',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
