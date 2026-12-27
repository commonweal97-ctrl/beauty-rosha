import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Верхняя панель с кнопкой «Назад» и заголовком «Настройки».
class SettingsBackButton extends StatelessWidget {
  /// Создаёт панель.
  const SettingsBackButton({required this.topPadding, super.key});

  /// Отступ сверху (MediaQuery.padding.top).
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
        child: Container(
          padding: EdgeInsets.only(top: topPadding, bottom: 4),
          color: context.colors.surface,
          child: Row(
            children: [
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  Icons.arrow_back,
                  color: context.colors.brand,
                  size: 22,
                ),
                onPressed: () => Navigator.pop(context),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
              Expanded(
                child: Text(
                  'Настройки',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
                  ),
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
