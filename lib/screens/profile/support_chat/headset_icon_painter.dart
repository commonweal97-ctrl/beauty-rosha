import 'package:material_ui/material_ui.dart';

/// Иконка гарнитуры (аватар поддержки).
class HeadsetIconPainter extends CustomPainter {
  /// Создаёт иконку.
  HeadsetIconPainter({required this.color});

  /// Цвет иконки.
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final scaleX = size.width / 24;
    final scaleY = size.height / 24;
    canvas
      ..scale(scaleX, scaleY)
      ..drawPath(
        Path()
          ..moveTo(3, 18)
          ..lineTo(3, 12)
          ..cubicTo(3, 7.03, 7.03, 3, 12, 3)
          ..cubicTo(16.97, 3, 21, 7.03, 21, 12)
          ..lineTo(21, 18),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(3, 19)
          ..cubicTo(3, 20.1, 3.9, 21, 5, 21)
          ..lineTo(6, 21)
          ..cubicTo(7.1, 21, 8, 20.1, 8, 19)
          ..lineTo(8, 16)
          ..cubicTo(8, 14.9, 7.1, 14, 6, 14)
          ..lineTo(3, 14),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(21, 19)
          ..cubicTo(21, 20.1, 20.1, 21, 19, 21)
          ..lineTo(18, 21)
          ..cubicTo(16.9, 21, 16, 20.1, 16, 19)
          ..lineTo(16, 16)
          ..cubicTo(16, 14.9, 16.9, 14, 18, 14)
          ..lineTo(21, 14),
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
