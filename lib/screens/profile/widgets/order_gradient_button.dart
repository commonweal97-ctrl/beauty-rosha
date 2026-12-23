import 'package:material_ui/material_ui.dart';

/// Кнопка с градиентом и тенью (действия в деталях заказа).
class OrderGradientButton extends StatelessWidget {
  /// Создаёт кнопку.
  const OrderGradientButton({
    required this.gradient,
    required this.shadowColor,
    required this.onTap,
    this.text,
    this.child,
    this.icon,
    super.key,
  });

  /// Градиент фона.
  final LinearGradient gradient;

  /// Цвет тени (с alpha 0.35).
  final Color shadowColor;

  /// Обработчик нажатия.
  final VoidCallback onTap;

  /// Текст (если нет [child]).
  final String? text;

  /// Произвольный дочерний виджет (приоритетнее [text]).
  final Widget? child;

  /// Иконка слева (опционально).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: gradient,
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          splashColor: Colors.white.withValues(alpha: 0.2),
          highlightColor: Colors.white.withValues(alpha: 0.1),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: Colors.white),
                      const SizedBox(width: 8),
                    ],
                    if (child != null)
                      child!
                    else if (text != null)
                      Text(
                        text!,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
