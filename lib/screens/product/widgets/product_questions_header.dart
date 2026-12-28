import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

String _pluralQuestions(int n) {
  final m10 = n % 10;
  final m100 = n % 100;
  if (m10 == 1 && m100 != 11) return 'вопрос';
  if ([2, 3, 4].contains(m10) && ![12, 13, 14].contains(m100)) {
    return 'вопроса';
  }
  return 'вопросов';
}

/// Верхняя панель экрана вопросов о товаре.
class ProductQuestionsHeader extends StatelessWidget {
  /// Создаёт шапку.
  const ProductQuestionsHeader({
    required this.topPadding,
    required this.questionCount,
    required this.onBack,
    required this.onAsk,
    super.key,
  });

  /// Верхний отступ (safe area).
  final double topPadding;

  /// Количество вопросов.
  final int questionCount;

  /// Закрывает экран.
  final VoidCallback onBack;

  /// Открывает форму вопроса.
  final VoidCallback onAsk;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      child: ColoredBox(
        color: context.colors.surface,
        child: Padding(
          padding: EdgeInsets.only(top: topPadding, bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(
                      Icons.arrow_back,
                      color: context.colors.error,
                      size: 22,
                    ),
                    onPressed: onBack,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 40,
                      minHeight: 40,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Вопросы о товаре',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$questionCount ${_pluralQuestions(questionCount)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: context.colors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    GestureDetector(
                      onTap: onAsk,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.brand,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.edit,
                              size: 14,
                              color: context.colors.surface,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Задать вопрос',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: context.colors.surface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
