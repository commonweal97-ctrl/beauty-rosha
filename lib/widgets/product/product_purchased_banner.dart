// lib/widgets/product/product_purchased_banner.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/rate_product_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Баннер «вы уже покупали / оцените товар».
class ProductPurchasedBanner extends StatefulWidget {
  /// Создаёт [ProductPurchasedBanner].
  const ProductPurchasedBanner({
    required this.productId,
    required this.item,
    super.key,
    this.purchased = false,
    this.alreadyRated = false,
  });

  /// ID товара.
  final int productId;

  /// Данные покупки (из истории заказов).
  final Map<String, dynamic> item;
  // 🔥 НОВОЕ: флаги из ProductDetail, чтобы не делать лишний запрос
  /// Уже куплен (флаг из ProductDetail).
  final bool purchased;

  /// Уже оценён (флаг из ProductDetail).
  final bool alreadyRated;

  @override
  State<ProductPurchasedBanner> createState() => _ProductPurchasedBannerState();
}

class _ProductPurchasedBannerState extends State<ProductPurchasedBanner>
    with SingleTickerProviderStateMixin {
  bool _shouldShow = false;
  bool _checked = false;
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );

    // 🔥 ИСПРАВЛЕНО: используем переданные флаги вместо запроса к API
    _checkPurchasedAndNotRated();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _checkPurchasedAndNotRated() {
    // 🔥 ИСПРАВЛЕНО: используем purchased и alreadyRated из ProductDetail
    // Больше не делаем лишний API-запрос!
    if (mounted) {
      setState(() {
        _shouldShow = widget.purchased && !widget.alreadyRated;
        _checked = true;
      });
      if (_shouldShow) {
        _animationController.forward();
      }
    }
  }

  void _openRateSheet() {
    RateProductSheet.show(context, widget.item, () {
      setState(() => _shouldShow = false);
    });
  }

  void _close() {
    _animationController.reverse().then((_) {
      if (mounted) setState(() => _shouldShow = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked || !_shouldShow) return const SizedBox();

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Контейнер со звёздами
            GestureDetector(
              onTap: _openRateSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 12,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        5,
                        (i) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            Icons.star,
                            size: 36,
                            color: context.colors.border,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Нажмите, чтобы оценить',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Крестик в правом верхнем углу
            Positioned(
              top: -12,
              right: -12,
              child: GestureDetector(
                onTap: _close,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.close,
                    size: 18,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
