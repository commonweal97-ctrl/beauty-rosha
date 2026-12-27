import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Диалог подтверждения очистки кэша.
///
/// Возвращает `true`, если пользователь нажал «Очистить», иначе `null`.
Future<bool?> showClearCacheDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Очистка кэша',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      content: Text(
        'Будут удалены сохранённые данные заказов, корзины и изображений. '
        'Это может ускорить работу приложения.',
        style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            'Отмена',
            style: TextStyle(color: context.colors.textMuted),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            'Очистить',
            style: TextStyle(
              color: context.colors.brand,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}
