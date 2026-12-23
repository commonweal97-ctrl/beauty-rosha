// lib/screens/profile/profile_widgets.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/skeletons/skeleton_box.dart';
import 'package:material_ui/material_ui.dart';

// ========================================================================
// ВСПОМОГАТЕЛЬНЫЕ ВИДЖЕТЫ
// ========================================================================

/// Горизонтальный разделитель (отступ) в профиле.
class ProfileDivider extends StatelessWidget {
  /// Создаёт разделитель.
  const ProfileDivider({super.key});
  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    thickness: 1,
    indent: 16,
    endIndent: 16,
    color: context.colors.surfaceAlt,
  );
}

/// Карточка-вкладка профиля (иконка + счётчик + подпись).
class ProfileTabCard extends StatelessWidget {
  /// Создаёт вкладку.
  const ProfileTabCard({
    required this.customIcon,
    required this.count,
    required this.label,
    required this.onTap,
    this.isLoading = false,
    super.key,
  });

  /// Кастомная иконка.
  final Widget customIcon;

  /// Счётчик (бейдж).
  final int count;

  /// Подпись.
  final String label;

  /// Тап.
  final VoidCallback onTap;

  /// Загрузка (скелетон вместо числа).
  final bool isLoading;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          customIcon,
          const SizedBox(height: 2),
          if (isLoading)
            const SkeletonBox(width: 28, height: 22, borderRadius: 6)
          else
            Text(
              '$count',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
          Text(
            label,
            style: TextStyle(fontSize: 14, color: context.colors.textPrimary),
          ),
        ],
      ),
    ),
  );
}

/// Пункт меню профиля (заголовок + подзаголовок + trailing).
class ProfileMenuItem extends StatelessWidget {
  /// Создаёт пункт.
  const ProfileMenuItem({
    required this.title,
    required this.onTap,
    super.key,
    this.subtitle,
    this.subtitleLoading = false,
    // Осознанно: см. обоснование выше (контекст)
    // ignore: avoid_field_initializers_in_const_classes
    // ignore: avoid_field_initializers_in_const_classes (const getter)
  }) : trailing = null;

  /// Заголовок.
  final String title;

  /// Подзаголовок (опционально).
  final String? subtitle;

  /// Загрузка подзаголовка (скелетон).
  final bool subtitleLoading;

  /// Виджет справа (стрелка/переключатель).
  final Widget? trailing;

  /// Тап.
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitleLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: SkeletonBox(width: 120, height: 12, borderRadius: 4),
                  )
                else if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 14,
                        color: context.colors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right,
            size: 22,
            color: context.colors.textDisabled,
          ),
        ],
      ),
    ),
  );
}

// ========================================================================
// КАСТОМНЫЕ ИКОНКИ
// ========================================================================

/// Painter иконки сердца (избранное).
class HeartPainter extends CustomPainter {
  /// Создаёт painter.
  HeartPainter({required this.color});

  /// Цвет.
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final scaleX = size.width / 23;
    final scaleY = size.height / 21;
    canvas.drawPath(
      Path()
        ..moveTo(11.5 * scaleX, 19.5 * scaleY)
        ..cubicTo(
          5.5 * scaleX,
          15 * scaleY,
          1 * scaleX,
          10.8 * scaleY,
          1 * scaleX,
          7 * scaleY,
        )
        ..cubicTo(
          1 * scaleX,
          4.2 * scaleY,
          3.1 * scaleX,
          1.5 * scaleY,
          6.5 * scaleX,
          1.5 * scaleY,
        )
        ..cubicTo(
          8 * scaleX,
          1.5 * scaleY,
          9.5 * scaleX,
          2 * scaleY,
          10.7 * scaleX,
          3 * scaleY,
        )
        ..lineTo(11.5 * scaleX, 3 * scaleY)
        ..lineTo(12.3 * scaleX, 2.2 * scaleY)
        ..cubicTo(
          13.5 * scaleX,
          1.3 * scaleY,
          15 * scaleX,
          1.5 * scaleY,
          16.5 * scaleX,
          1.5 * scaleY,
        )
        ..cubicTo(
          19.9 * scaleX,
          1.5 * scaleY,
          22 * scaleX,
          4.2 * scaleY,
          22 * scaleX,
          7 * scaleY,
        )
        ..cubicTo(
          22 * scaleX,
          10.8 * scaleY,
          17.5 * scaleX,
          15 * scaleY,
          11.5 * scaleX,
          19.5 * scaleY,
        )
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Painter иконки звезды (оценка).
class StarPainter extends CustomPainter {
  /// Создаёт painter.
  StarPainter({required this.color});

  /// Цвет.
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.scale(size.width / 24);
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    canvas.drawPath(
      Path()
        ..moveTo(12, 2)
        ..lineTo(15.09, 8.26)
        ..lineTo(22, 9.27)
        ..lineTo(17, 14.14)
        ..lineTo(18.18, 21.02)
        ..lineTo(12, 17.77)
        ..lineTo(5.82, 21.02)
        ..lineTo(7, 14.14)
        ..lineTo(2, 9.27)
        ..lineTo(8.91, 8.26)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Painter иконки покупок.
class PurchasesIconPainter extends CustomPainter {
  /// Создаёт painter.
  PurchasesIconPainter({required this.color});

  /// Цвет.
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.scale(size.width / 24);
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    canvas.drawPath(
      Path()
        ..moveTo(6, 2)
        ..lineTo(3, 6)
        ..lineTo(3, 20)
        ..cubicTo(3, 21.1, 3.9, 22, 5, 22)
        ..lineTo(19, 22)
        ..cubicTo(20.1, 22, 21, 21.1, 21, 20)
        ..lineTo(21, 6)
        ..lineTo(18, 2)
        ..close(),
      paint,
    );
    canvas.drawLine(const Offset(3, 6), const Offset(21, 6), paint);
    canvas.drawPath(
      Path()
        ..moveTo(16, 10)
        ..cubicTo(16, 12.2, 14.2, 14, 12, 14)
        ..cubicTo(9.8, 14, 8, 12.2, 8, 10),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Painter иконки листа ожидания.
class WaitlistIconPainter extends CustomPainter {
  /// Создаёт painter.
  WaitlistIconPainter({required this.color});

  /// Цвет.
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.scale(size.width / 24);
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    canvas.drawCircle(const Offset(12, 12), 10, paint);
    canvas.drawLine(const Offset(12, 12), const Offset(12, 6), paint);
    canvas.drawLine(const Offset(12, 12), const Offset(16, 14), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
