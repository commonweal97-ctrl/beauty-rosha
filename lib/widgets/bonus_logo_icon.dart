import 'package:material_ui/material_ui.dart';

/// Кастомная иконка «Б» (бонусы) — скруглённый квадрат, повёрнутый на -15°,
/// с белой жирной «Б» по центру.
class BonusLogoIcon extends StatelessWidget {
  /// Создаёт [BonusLogoIcon].
  const BonusLogoIcon({super.key, this.size = 20, this.color});

  /// Размер иконки.
  final double size;

  /// Цвет (null = brand).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? const Color(0xFFDD1847); // brand red
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _BonusLogoPainter(color: c)),
    );
  }
}

class _BonusLogoPainter extends CustomPainter {
  _BonusLogoPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    // 1. Скруглённый квадрат, повёрнутый на -15°
    final side = w * 0.72; // сторона квадрата (с учётом поворота)
    final rect = Rect.fromCenter(center: center, width: side, height: side);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.18));

    canvas.save();
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.2618); // -15° в радианах
    canvas.translate(-center.dx, -center.dy);

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, fill);

    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    canvas.restore();

    // 2. Белая буква «Б» по центру (без поворота — ровно)
    final textPainter = TextPainter(
      text: TextSpan(
        text: 'Б',
        style: TextStyle(
          color: Colors.white,
          fontSize: w * 0.48, // размер буквы (подобрано визуально)
          fontWeight: FontWeight.w900,
          height: 1,
          letterSpacing: -0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();

    final textOffset = Offset(
      center.dx - textPainter.width / 2,
      center.dy - textPainter.height / 2,
    );
    textPainter.paint(canvas, textOffset);
  }

  @override
  bool shouldRepaint(covariant _BonusLogoPainter old) => old.color != color;
}
