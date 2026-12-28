// lib/screens/widgets/main_shell_menu_tab.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/menu_provider.dart';
import 'package:beauty_rosha/widgets/mobile_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Вкладка «Меню» с состояниями загрузки и недоступности.
class MainShellMenuTab extends StatelessWidget {
  /// Создаёт вкладку меню.
  const MainShellMenuTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MenuProvider>(
      builder: (context, menu, _) {
        if (menu.isLoading || !menu.isMenuReady) {
          return ColoredBox(
            color: context.colors.surface,
            child: Center(
              child: CircularProgressIndicator(color: context.colors.brand),
            ),
          );
        }
        if (menu.data == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            menu.loadMenu();
          });
          return ColoredBox(
            color: context.colors.surface,
            child: Center(
              child: Text(
                'Меню недоступно',
                style: TextStyle(color: context.colors.textMuted),
              ),
            ),
          );
        }
        if (menu.data!.banners.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            menu.loadBanners(); // 🔥 только баннеры (без isLoading)
          });
        }
        return MobileMenu(
          menuData: menu.data!,
          isIconsPreloading: menu.isIconsPreloading,
          onNotificationsTap: () {
            menu.onOpenNotifications?.call();
          },
        );
      },
    );
  }
}
