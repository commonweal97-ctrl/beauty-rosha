import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Выбор оценки товара звёздами (1–5).
class RateProductRatingSelector extends StatelessWidget {
  /// Создаёт выбор оценки.
  const RateProductRatingSelector({
    required this.rating,
    required this.isEdit,
    required this.onChanged,
    super.key,
  });

  /// Текущая оценка (1–5).
  final int rating;

  /// Режим редактирования отзыва.
  final bool isEdit;

  /// Изменение оценки.
  final ValueChanged<int> onChanged;

  static const _labels = [
    'Всё очень плохо',
    'Плюсов почти нет',
    'Могло быть и лучше',
    'Хороший товар',
    'Всё здорово',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: Text(
            isEdit ? 'Измените ваш отзыв' : 'Ваша оценка',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            5,
            (i) => GestureDetector(
              onTap: () => onChanged(i + 1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.star,
                  size: 48,
                  color: i < rating
                      ? context.colors.warning
                      : context.colors.border,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            _labels[rating - 1],
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: context.colors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
