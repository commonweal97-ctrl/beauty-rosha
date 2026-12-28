// lib/screens/profile/widgets/purchases_header.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/plural.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Закреплённый хедер экрана покупок.
class PurchasesHeader extends StatelessWidget {
  /// Создаёт хедер.
  const PurchasesHeader({
    required this.topPadding,
    required this.count,
    super.key,
  });

  /// Верхний отступ.
  final double topPadding;

  /// Количество товаров.
  final int count;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness:
              Theme.of(context).brightness == Brightness.dark
              ? Brightness.light
              : Brightness.dark,
          statusBarBrightness: Theme.of(context).brightness == Brightness.dark
              ? Brightness.dark
              : Brightness.light,
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
          child: Container(
            padding: EdgeInsets.only(top: topPadding, bottom: 12),
            color: context.colors.surface,
            child: Row(
              children: [
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    color: context.colors.error,
                    size: 22,
                  ),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Купленные товары',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      Text(
                        '$count ${itemsWord(count)}',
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
      ),
    );
  }
}
