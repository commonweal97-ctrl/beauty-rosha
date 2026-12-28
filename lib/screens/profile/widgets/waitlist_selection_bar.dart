import 'package:beauty_rosha/core/app_colors.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Панель массового выбора товаров в листе ожидания.
class WaitlistSelectionBar extends StatelessWidget {
  /// Создаёт панель выбора.
  const WaitlistSelectionBar({
    required this.allSelected,
    required this.selectedCount,
    required this.onToggleAll,
    required this.onShare,
    required this.onRemove,
    super.key,
  });

  /// Выбраны ли все товары.
  final bool allSelected;

  /// Количество выбранных товаров.
  final int selectedCount;

  /// Переключает выбор всех товаров.
  final VoidCallback onToggleAll;

  /// Поделиться выбранными товарами.
  final VoidCallback onShare;

  /// Удаляет выбранные товары.
  final VoidCallback onRemove;

  bool get _hasSelection => selectedCount > 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: onToggleAll,
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: allSelected,
                    onChanged: (_) => onToggleAll(),
                    activeColor: context.colors.brand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Все',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const Spacer(),
          if (_hasSelection)
            Text(
              '$selectedCount',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.colors.brand,
              ),
            ),
          if (_hasSelection) const SizedBox(width: 12),
          _buildShareBtn(context),
          const SizedBox(width: 8),
          _buildIconBtn(context, Icons.delete_outline, onRemove),
        ],
      ),
    );
  }

  Widget _buildIconBtn(
    BuildContext context,
    IconData icon,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: _hasSelection ? onTap : null,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(19)),
        child: Icon(
          icon,
          size: 22,
          color: _hasSelection
              ? context.colors.brand
              : context.colors.textDisabled,
        ),
      ),
    );
  }

  Widget _buildShareBtn(BuildContext context) {
    return GestureDetector(
      onTap: _hasSelection ? onShare : null,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(19)),
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: SvgPicture.asset(
            'assets/icons/share.svg',
            width: 20,
            height: 20,
            colorFilter: ColorFilter.mode(
              _hasSelection
                  ? context.colors.textSecondary
                  : context.colors.textDisabled,
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
  }
}
