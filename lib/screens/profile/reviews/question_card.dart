import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/profile/reviews/question_detail_sheet.dart';
import 'package:material_ui/material_ui.dart';

String _imageUrl(String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('http')) return url;
  return '${ApiConfig.baseUrl}/$url';
}

/// Карточка вопроса покупателя (статус, товар, текст, ответ магазина).
class QuestionCard extends StatelessWidget {
  /// Создаёт карточку.
  const QuestionCard({required this.q, super.key});

  /// Данные вопроса (ответ API).
  final QuestionMap q;

  @override
  Widget build(BuildContext context) {
    final hasAnswer = asString(q['answer']) != null;
    final statusClass = hasAnswer ? 'answered' : 'waiting';
    final statusLabel = hasAnswer ? 'Отвечен' : 'Ждёт ответа';
    final name = asString(q['product_name']) ?? '';
    final text = asString(q['text']) ?? '';
    final answer = asString(q['answer']) ?? '';
    final date = asString(q['created_at']) ?? '';
    final image = asString(q['main_image_card']) ?? asString(q['main_image']);

    return GestureDetector(
      onTap: () => showQuestionDetailSheet(context, q),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.colors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 56,
                height: 74,
                child: image != null
                    ? AppCachedImage(
                        imageUrl: _imageUrl(image),
                        fit: BoxFit.cover,
                        placeholder: (_, _) =>
                            Container(color: context.colors.surfaceAlt),
                        errorWidget: (_, _, _) =>
                            Container(color: context.colors.surfaceAlt),
                      )
                    : Container(color: context.colors.surfaceAlt),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusClass == 'answered'
                          ? context.colors.successBg
                          : context.colors.brandLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusClass == 'answered'
                            ? context.colors.success
                            : context.colors.brand,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  if (answer.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.colors.surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ответ магазина',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.colors.success,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            answer,
                            style: TextStyle(
                              fontSize: 13,
                              color: context.colors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    date.length >= 10 ? date.substring(0, 10) : date,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
