import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:beauty_rosha/widgets/city_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Подсказка-маскот выбора города (1 раз, prefs).
class CatCityHint {
  /// Ключ prefs (`cat_city_hint_seen`).
  static const prefsKey = 'cat_city_hint_seen';
  static OverlayEntry? _overlayEntry;
  static bool _isShowing = false;

  /// Показывает подсказку (если ещё не видел).
  static Future<void> maybeShow(
    BuildContext context, {
    required Rect cityRect,
  }) async {
    if (!context.mounted) return;
    if (_isShowing) return;

    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool(prefsKey) ?? false;
    if (seen) return;
    if (!context.mounted) return;

    _isShowing = true;
    try {
      _overlayEntry?.remove();
      _overlayEntry = OverlayEntry(
        builder: (ctx) =>
            _CatCityHintOverlay(cityRect: cityRect, onClose: () {}),
      );
      Overlay.of(context, rootOverlay: true).insert(_overlayEntry!);
      await prefs.setBool(prefsKey, true);
    } on Exception catch (_) {
    } finally {
      _isShowing = false;
    }
  }

  /// Сбрасывает флаг (для тестов/отладки).
  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey);
  }
}

class _CatCityHintOverlay extends StatefulWidget {
  const _CatCityHintOverlay({required this.cityRect, required this.onClose});
  final Rect cityRect;
  final VoidCallback onClose;

  @override
  State<_CatCityHintOverlay> createState() => _CatCityHintOverlayState();
}

class _CatCityHintOverlayState extends State<_CatCityHintOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeIn;
  int _step = 1;

  @override
  void initState() {
    super.initState();
    _fadeIn = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
  }

  @override
  void dispose() {
    _fadeIn.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_step == 1) {
      setState(() => _step = 2);
    } else {
      _close();
    }
  }

  Future<void> _close() async {
    // Сохраняем флаг
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(CatCityHint.prefsKey, true);
    // OverlayEntry СРАЗУ (не ждём анимации) — иначе GestureDetector блокирует.
    CatCityHint._overlayEntry?.remove();
    CatCityHint._overlayEntry = null;
    // Анимация исчезновения (для плавности, но OverlayEntry уже удалён)
    if (mounted) await _fadeIn.reverse();
  }

  void _openCityPicker(BuildContext context) {
    // 1. Закрываем котика + затемнение (OverlayEntry)
    _close();
    // 2. Открываем CityPicker через корневой Navigator приложения
    //    (как в шапке, но с явным rootNavigator)
    final navState = Navigator.of(context, rootNavigator: true);
    showModalBottomSheet<void>(
      context: navState.context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => CityPicker(
        onSelect: (city, country) {
          // pop делает _selectCity в CityPicker
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    const catSize = 220.0;
    final catLeft = screenWidth - catSize + 20;
    final catTop = screenHeight - catSize - 30;

    final bubbleWidth = (screenWidth * 0.55).clamp(200.0, 280.0);
    const bubbleLeft = 16.0;
    final bubbleTop = catTop - 20;

    return Material(
      color: Colors.transparent,
      child: AnimatedBuilder(
        animation: _fadeIn,
        builder: (context, _) {
          final opacity = _fadeIn.value;
          return Stack(
            children: [
              // Затемнение (без spotlight)
              Positioned.fill(
                child: GestureDetector(
                  onTap: _nextStep,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.6 * opacity),
                  ),
                ),
              ),

              // Котик
              Positioned(
                left: catLeft,
                top: catTop,
                width: catSize,
                height: catSize,
                child: Opacity(
                  opacity: opacity,
                  child: GestureDetector(
                    onTap: _nextStep,
                    child: CatWidget(size: catSize, onTap: _nextStep),
                  ),
                ),
              ),

              // Облачко с текстом
              Positioned(
                left: bubbleLeft,
                top: bubbleTop,
                width: bubbleWidth,
                child: Opacity(
                  opacity: opacity,
                  child: CustomPaint(
                    painter: _BubbleWithTailPainter(
                      color: context.colors.surface,
                      tailRight: 24,
                      tailSize: 20,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _step == 1
                                ? 'Привет! Меня зовут кошечка Аля.'
                                : 'Выберите город доставки.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _step == 1
                                ? 'Я тут, чтобы помогать.'
                                : 'Расскажите, куда будем доставлять '
                                      'ваши заказчики',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              height: 1.35,
                              color: context.colors.textSecondary,
                            ),
                          ),

                          if (_step == 2) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => _openCityPicker(context),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFDC1847),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Установить город',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BubbleWithTailPainter extends CustomPainter {
  _BubbleWithTailPainter({
    required this.color,
    required this.tailRight,
    required this.tailSize,
  });
  final Color color;
  final double tailRight;
  final double tailSize;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const radius = 16.0;

    final bodyHeight = size.height - tailSize * 0.6;
    final bodyRect = Rect.fromLTWH(0, 0, size.width, bodyHeight);
    final bodyRRect = RRect.fromRectAndRadius(
      bodyRect,
      const Radius.circular(radius),
    );

    final path = Path()..addRRect(bodyRRect);

    final baseRight = size.width - tailRight;
    final baseLeft = baseRight - tailSize;
    final baseY = bodyRect.bottom - 2;
    final tipX = baseRight + 4;
    final tipY = size.height;

    final tailPath = Path()
      ..moveTo(baseLeft, baseY)
      ..lineTo(baseRight, baseY)
      ..lineTo(tipX, tipY)
      ..close();

    final combined = Path.combine(PathOperation.union, path, tailPath);

    canvas.save();
    // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
    canvas.translate(0, 4);
    canvas.drawPath(
      combined,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.restore();

    canvas.drawPath(combined, paint);
  }

  @override
  bool shouldRepaint(covariant _BubbleWithTailPainter old) =>
      old.color != color ||
      old.tailRight != tailRight ||
      old.tailSize != tailSize;
}
