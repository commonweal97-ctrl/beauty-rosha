import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Пустое состояние списка вопросов о товаре.
class ProductQuestionsEmpty extends StatelessWidget {
  /// Создаёт пустое состояние.
  const ProductQuestionsEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.question_answer_outlined,
            size: 64,
            color: context.colors.border,
          ),
          const SizedBox(height: 16),
          Text(
            'Вопросов пока нет',
            style: TextStyle(fontSize: 16, color: context.colors.textMuted),
          ),
          const SizedBox(height: 8),
          Text(
            'Будьте первым, кто задаст вопрос',
            style: TextStyle(fontSize: 14, color: context.colors.textDisabled),
          ),
        ],
      ),
    );
  }
}
