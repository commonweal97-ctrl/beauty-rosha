// lib/widgets/product/product_tabs_header.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Заголовок вкладок «Смотрите также» / «Покупают вместе».
class ProductTabsHeader extends StatelessWidget {
  /// Создаёт заголовок вкладок.
  const ProductTabsHeader({
    required this.showAlsoTab,
    required this.onChanged,
    super.key,
    this.headerKey,
  });

  /// Активна ли вкладка «Смотрите также».
  final bool showAlsoTab;

  /// Колбэк смены вкладки (true — «Смотрите также», false — «Покупают вместе»).
  final ValueChanged<bool> onChanged;

  /// Ключ контейнера (для скролла к заголовку).
  final Key? headerKey;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        key: headerKey,
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _Tab(
                text: 'Смотрите также',
                isActive: showAlsoTab,
                onTap: () => onChanged(true),
              ),
              const SizedBox(width: 8),
              _Tab(
                text: 'Покупают вместе',
                isActive: !showAlsoTab,
                onTap: () => onChanged(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.text, required this.isActive, required this.onTap});

  final String text;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? context.colors.surfaceAlt : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive
                    ? context.colors.textPrimary
                    : context.colors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
