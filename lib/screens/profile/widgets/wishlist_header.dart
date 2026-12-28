import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/plural.dart';
import 'package:material_ui/material_ui.dart';

/// Верхняя панель экрана избранного.
class WishlistHeader extends StatelessWidget {
  /// Создаёт шапку.
  const WishlistHeader({
    required this.topPadding,
    required this.itemCount,
    required this.onBack,
    super.key,
  });

  /// Верхний отступ (safe area).
  final double topPadding;

  /// Количество товаров в избранном.
  final int itemCount;

  /// Закрывает экран.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      child: ColoredBox(
        color: context.colors.surface,
        child: Padding(
          padding: EdgeInsets.only(top: topPadding, bottom: 12),
          child: Row(
            children: [
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  Icons.arrow_back,
                  color: context.colors.error,
                  size: 22,
                ),
                onPressed: onBack,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Избранное',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    Text(
                      '$itemCount ${itemsWord(itemCount)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
      ),
    );
  }
}
