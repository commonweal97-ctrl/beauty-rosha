import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Кнопка отмены заказа с индикатором загрузки.
class OrderCancelButton extends StatelessWidget {
  /// Создаёт кнопку отмены.
  const OrderCancelButton({
    required this.isCancelling,
    required this.onCancel,
    super.key,
  });

  /// Идёт ли отмена заказа.
  final bool isCancelling;

  /// Запускает отмену заказа.
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: isCancelling ? null : onCancel,
          child: isCancelling
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.colors.textMuted,
                  ),
                )
              : Text(
                  'Отменить заказ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textMuted,
                  ),
                ),
        ),
      ),
    );
  }
}
