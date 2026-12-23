import 'dart:async';
import 'dart:math';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Аватар-кошка с «моргающим» эффектом (SSOT).
///
/// Используется в хедере профиля (`ProfileHeader`) и на экране
/// неавторизованного профиля. Таймер блика 4–7 сек, смена кадров
/// `cat_avatar.png` / `cat_avatar_blink.png`.
class BlinkCatAvatar extends StatefulWidget {
  /// Создаёт [BlinkCatAvatar].
  const BlinkCatAvatar({
    super.key,
    this.size = 48,
    this.borderRadius = 14,
    this.clipOval = false,
    this.showBackground = true,
  });

  /// Размер аватара (квадрат).
  final double size;

  /// Радиус скругления (если не [clipOval]).
  final double borderRadius;

  /// Обрезать по кругу (unauthorized-экран) вместо скруглённого квадрата.
  final bool clipOval;

  /// Рисовать подложку (фон + рамка). В unauthorized — false (морда на фоне).
  final bool showBackground;

  @override
  State<BlinkCatAvatar> createState() => _BlinkCatAvatarState();
}

class _BlinkCatAvatarState extends State<BlinkCatAvatar> {
  Timer? _blinkTimer;
  bool _isBlinking = false;

  @override
  void initState() {
    super.initState();
    _scheduleBlink();
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    super.dispose();
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    final delay = Duration(seconds: 4 + Random().nextInt(4));
    _blinkTimer = Timer(delay, () {
      if (!mounted) return;
      setState(() => _isBlinking = true);
      Future<void>.delayed(const Duration(milliseconds: 100), () {
        if (!mounted) return;
        setState(() => _isBlinking = false);
        _scheduleBlink();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final stack = Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/images/cat_avatar.png', fit: BoxFit.contain),
        Opacity(
          opacity: _isBlinking ? 1.0 : 0.0,
          child: Image.asset(
            'assets/images/cat_avatar_blink.png',
            fit: BoxFit.contain,
          ),
        ),
      ],
    );

    if (widget.clipOval) {
      return ClipOval(
        child: SizedBox(width: widget.size, height: widget.size, child: stack),
      );
    }

    if (!widget.showBackground) {
      return SizedBox(width: widget.size, height: widget.size, child: stack);
    }

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: context.colors.brandLight.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: context.colors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius - 1),
        child: Padding(padding: const EdgeInsets.all(3), child: stack),
      ),
    );
  }
}
