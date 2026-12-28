import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/profile/widgets/wishlist_search_field.dart';
import 'package:material_ui/material_ui.dart';

/// Пустое состояние избранного с полем поиска.
class WishlistEmptyView extends StatelessWidget {
  /// Создаёт пустое состояние.
  const WishlistEmptyView({
    required this.searchController,
    required this.onRefresh,
    super.key,
  });

  /// Контроллер поиска.
  final TextEditingController searchController;

  /// Перезагружает список с первой страницы.
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),
        WishlistSearchField(controller: searchController, onRefresh: onRefresh),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.favorite_border,
                    size: 64,
                    color: context.colors.textDisabled,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'В избранном пока ничего нет',
                    style: TextStyle(
                      fontSize: 16,
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
