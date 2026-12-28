import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Нижняя панель с кнопкой отправки отзыва.
class RateProductSubmitBar extends StatelessWidget {
  /// Создаёт панель отправки.
  const RateProductSubmitBar({
    required this.isSending,
    required this.isEdit,
    required this.onSubmit,
    required this.bottomPadding,
    super.key,
  });

  /// Идёт ли отправка.
  final bool isSending;

  /// Режим редактирования отзыва.
  final bool isEdit;

  /// Отправляет отзыв.
  final VoidCallback onSubmit;

  /// Нижний отступ (safe area).
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        bottomPadding > 0 ? bottomPadding + 8 : 16,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: isSending
              ? null
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [context.colors.brand, context.colors.brandDark],
                ),
          color: isSending ? context.colors.textDisabled : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: isSending ? null : onSubmit,
            borderRadius: BorderRadius.circular(14),
            splashColor: Colors.white.withValues(alpha: 0.2),
            highlightColor: Colors.white.withValues(alpha: 0.1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Center(
                child: isSending
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isEdit
                              ? 'Сохранить изменения'
                              : 'Отправить на проверку',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
