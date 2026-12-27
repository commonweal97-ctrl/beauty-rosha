import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:material_ui/material_ui.dart';

String _imageUrl(String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('http')) return url;
  return '${ApiConfig.baseUrl}/$url';
}

/// Карта вопроса (ответ API).
typedef QuestionMap = Map<String, dynamic>;

/// Bottom sheet с деталями вопроса (ответ магазина, переход к товару).
void showQuestionDetailSheet(BuildContext context, QuestionMap q) {
  final brand = asString(q['brand']) ?? 'Без бренда';
  final name = asString(q['product_name']) ?? '';
  final text = asString(q['text']) ?? '';
  final answer = asString(q['answer']) ?? '';
  final date = asString(q['created_at']) ?? '';
  final image = asString(q['main_image_card']) ?? asString(q['main_image']);
  final slug = asString(q['product_slug']) ?? '';
  final statusClass = answer.isNotEmpty ? 'answered' : 'waiting';

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (ctx, scrollController) => Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              decoration: BoxDecoration(
                color: context.colors.surface,
                border: Border(
                  bottom: BorderSide(color: context.colors.surfaceAlt),
                ),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: AppCachedImage(
                      imageUrl: _imageUrl(image),
                      width: 44,
                      height: 58,
                      fit: BoxFit.cover,
                      placeholder: (_, _) =>
                          Container(color: context.colors.surfaceAlt),
                      errorWidget: (_, _, _) =>
                          Container(color: context.colors.surfaceAlt),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          brand,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.textMuted,
                          ),
                        ),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: context.colors.surfaceAlt,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.close,
                        size: 18,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: statusClass == 'answered'
                            ? context.colors.successBg
                            : context.colors.brandLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            statusClass == 'answered'
                                ? 'Ответ видят все'
                                : 'Ждёт ответа',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: statusClass == 'answered'
                                  ? context.colors.success
                                  : context.colors.brand,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            statusClass == 'answered'
                                ? 'Другие покупатели смогут прочитать его '
                                      'в карточке товара'
                                : 'Продавец получит ваш вопрос и постарается '
                                      'ответить в течение 3 дней',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      date.length >= 10 ? date.substring(0, 10) : date,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      text,
                      style: TextStyle(
                        fontSize: 16,
                        color: context.colors.textPrimary,
                        height: 1.5,
                      ),
                    ),
                    if (answer.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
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
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: context.colors.success,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              answer,
                              style: TextStyle(
                                fontSize: 15,
                                color: context.colors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: 12 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: BoxDecoration(
                color: context.colors.surface,
                border: Border(
                  top: BorderSide(color: context.colors.surfaceAlt),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (slug.isNotEmpty) {
                      MainShell.push<void>(
                        context,
                        ProductDetailScreen(slug: slug),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.colors.brand,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Перейти к товару',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
