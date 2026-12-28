// lib/widgets/product_card_painters.dart
import 'package:material_ui/material_ui.dart';

/// Рисует иконку корзины.
class ProductCardCartIconPainter extends CustomPainter {
  /// Создаёт painter.
  ProductCardCartIconPainter({required this.color});

  /// Цвет иконки.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final scale = size.width / 24;
    canvas
      ..scale(scale)
      ..drawCircle(const Offset(8, 20.5), 2, paint)
      ..drawCircle(const Offset(19, 20.5), 2, paint);

    final path = Path()
      ..moveTo(2, 2)
      ..lineTo(5, 2)
      ..lineTo(7.5, 14.5)
      ..cubicTo(7.7, 15.3, 8.5, 16, 9.5, 16)
      ..lineTo(19, 16)
      ..cubicTo(20, 16, 20.8, 15.3, 21, 14.5)
      ..lineTo(22.5, 6.5)
      ..lineTo(6.5, 6.5);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Рисует контур сердечка избранного.
class ProductCardHeartOutlinePainter extends CustomPainter {
  /// Создаёт painter.
  ProductCardHeartOutlinePainter({required this.color});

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

/// Рисует заполненное сердечко избранного.
class ProductCardHeartFilledPainter extends CustomPainter {
  /// Создаёт painter.
  ProductCardHeartFilledPainter({required this.color});

  /// Цвет иконки.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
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
