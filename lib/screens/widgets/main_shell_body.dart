// lib/screens/widgets/main_shell_body.dart
import 'package:beauty_rosha/widgets/bottom_nav.dart';
import 'package:material_ui/material_ui.dart';

/// Каркас MainShell: вкладки с навигаторами и нижняя панель.
class MainShellBody extends StatelessWidget {
  /// Создаёт каркас.
  const MainShellBody({
    required this.currentIndex,
    required this.visitedTabs,
    required this.navigatorKeys,
    required this.cartCount,
    required this.onTabChanged,
    required this.buildTabPage,
    super.key,
  });

  /// Активная вкладка.
  final int currentIndex;

  /// Посещённые вкладки.
  final Set<int> visitedTabs;

  /// Ключи навигаторов вкладок.
  final List<GlobalKey<NavigatorState>> navigatorKeys;

  /// Количество товаров в корзине.
  final int cartCount;

  /// Переключение вкладки.
  final ValueChanged<int> onTabChanged;

  /// Построение корневой страницы вкладки.
  final Widget Function(int index) buildTabPage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,

      body: IndexedStack(
        index: currentIndex,
        children: List.generate(4, (index) {
          // Lazy: создаём Navigator только если таб был посещён (или текущий)
          if (!visitedTabs.contains(index) && index != currentIndex) {
            return const SizedBox.shrink();
          }
          return Navigator(
            key: navigatorKeys[index],
            onGenerateRoute: (settings) {
              return MaterialPageRoute<void>(
                builder: (_) => buildTabPage(index),
              );
            },
          );
        }),
      ),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: BottomNav(
          currentIndex: currentIndex,
          onTap: onTabChanged,
          cartCount: cartCount,
        ),
      ),
    );
  }
}
