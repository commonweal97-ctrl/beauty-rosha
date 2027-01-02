import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/profile/assistant_chat_screen.dart';
import 'package:beauty_rosha/screens/profile/widgets/blink_cat_avatar.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Кнопка-строка поиска в AppHeader.
class AppHeaderSearchBar extends StatelessWidget {
  /// Создаёт строку поиска.
  const AppHeaderSearchBar({
    required this.progress,
    required this.onTap,
    super.key,
  });

  /// Прогресс сворачивания хедера (0..1).
  final double progress;

  /// Открывает экран поиска.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.colors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              const SizedBox(width: 16),
              SvgPicture.asset(
                'assets/icons/search.svg',
                width: 28,
                height: 28,
                colorFilter: ColorFilter.mode(
                  Color.lerp(context.colors.brand, context.colors.error, p)!,
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Поиск товаров',
                  style: TextStyle(
                    color: context.colors.textMuted,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const AssistantChatScreen(),
                    ),
                  );
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Аля AI',
                        style: TextStyle(
                          color: context.colors.brand,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const BlinkCatAvatar(size: 36, showBackground: false),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
