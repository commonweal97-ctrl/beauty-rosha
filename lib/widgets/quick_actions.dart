// lib/widgets/quick_actions.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/profile/orders_screen.dart';
import 'package:beauty_rosha/screens/profile/purchases_screen.dart';
import 'package:beauty_rosha/screens/service/service_screen.dart';
import 'package:beauty_rosha/widgets/qr_popup.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Быстрые действия (вход, избранное, …).
class QuickActions extends StatelessWidget {
  /// Создаёт блок.
  const QuickActions({super.key});

  void _handleRestrictedAction(BuildContext context, Widget screen) {
    final isLoggedIn = context.read<AuthProvider>().isLoggedIn;
    if (!isLoggedIn) {
      MainShell.push<void>(context, const LoginScreen());
      return;
    }
    MainShell.push<void>(context, screen);
  }

  void _showQrPopup(BuildContext context) {
    QrPopup.show(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ActionButton(
            label: 'Б-Запись',
            onTap: () async {
              final url = Uri.parse('https://запись.бьютироща.рф');
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
            },
            child: CustomPaint(
              size: const Size(28, 28),
              painter: _CalendarIconPainter(color: context.colors.brand),
            ),
          ),
          _ActionButton(
            label: 'Сервис',
            onTap: () =>
                _handleRestrictedAction(context, const ServiceScreen()),
            child: Icon(
              Icons.build_outlined,
              size: 28,
              color: context.colors.brand,
            ),
          ),
          GestureDetector(
            onTap: () => _showQrPopup(context),
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [const Color(0xFFF0506E), context.colors.brand],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: context.colors.brand.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/qrcode.svg',
                  width: 32,
                  height: 32,
                ),
              ),
            ),
          ),
          _ActionButton(
            label: 'Куплено',
            onTap: () =>
                _handleRestrictedAction(context, const PurchasesScreen()),
            child: CustomPaint(
              size: const Size(28, 28),
              painter: _PurchasesIconPainter(color: context.colors.brand),
            ),
          ),
          _ActionButton(
            label: 'Заказы',
            onTap: () => _handleRestrictedAction(context, const OrdersScreen()),
            child: CustomPaint(
              size: const Size(28, 28),
              painter: _TrackIconPainter(color: context.colors.brand),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.child,
    required this.onTap,
  });
  final String label;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 62, // ← было 56, стало 62
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize:
                    11, // ← было 10, стало 11 (чуть меньше для вместимости)
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.visible, // ← не обрезать
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarIconPainter extends CustomPainter {
  _CalendarIconPainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final scale = size.width / 24;
    canvas.scale(scale);
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    canvas.drawRRect(
      RRect.fromLTRBR(3, 4, 21, 22, const Radius.circular(2)),
      paint,
    );
    canvas.drawLine(const Offset(16, 2), const Offset(16, 6), paint);
    canvas.drawLine(const Offset(8, 2), const Offset(8, 6), paint);
    canvas.drawLine(const Offset(3, 10), const Offset(21, 10), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PurchasesIconPainter extends CustomPainter {
  _PurchasesIconPainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final scale = size.width / 24;
    canvas.scale(scale);
    final path = Path()
      ..moveTo(6, 2)
      ..lineTo(3, 6)
      ..lineTo(3, 20)
      ..cubicTo(3, 21.1, 3.9, 22, 5, 22)
      ..lineTo(19, 22)
      ..cubicTo(20.1, 22, 21, 21.1, 21, 20)
      ..lineTo(21, 6)
      ..lineTo(18, 2)
      ..close();
    canvas.drawPath(path, paint);
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    canvas.drawLine(const Offset(3, 6), const Offset(21, 6), paint);
    final path2 = Path()
      ..moveTo(16, 10)
      ..cubicTo(16, 12.2, 14.2, 14, 12, 14)
      ..cubicTo(9.8, 14, 8, 12.2, 8, 10);
    canvas.drawPath(path2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TrackIconPainter extends CustomPainter {
  _TrackIconPainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final scale = size.width / 24;
    canvas.scale(scale);
    final path = Path()
      ..moveTo(21, 16)
      ..lineTo(21, 8)
      ..cubicTo(21, 7.3, 20.6, 6.5, 20, 6.27)
      ..lineTo(13, 2.27)
      ..cubicTo(12.4, 2, 11.6, 2, 11, 2.27)
      ..lineTo(4, 6.27)
      ..cubicTo(3.4, 6.5, 3, 7.3, 3, 8)
      ..lineTo(3, 16)
      ..cubicTo(3, 16.7, 3.4, 17.5, 4, 17.73)
      ..lineTo(11, 21.73)
      ..cubicTo(11.6, 22, 12.4, 22, 13, 21.73)
      ..lineTo(20, 17.73)
      ..cubicTo(20.6, 17.5, 21, 16.7, 21, 16)
      ..close();
    canvas.drawPath(path, paint);
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    canvas.drawLine(const Offset(3.27, 6.96), const Offset(12, 12.01), paint);
    canvas.drawLine(const Offset(12, 12.01), const Offset(20.73, 6.96), paint);
    canvas.drawLine(const Offset(12, 22.08), const Offset(12, 12), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
