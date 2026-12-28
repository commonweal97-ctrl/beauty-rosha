import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/profile/widgets/waitlist_search_field.dart';
import 'package:material_ui/material_ui.dart';

/// Пустое состояние листа ожидания с полем поиска.
class WaitlistEmptyView extends StatelessWidget {
  /// Создаёт пустое состояние.
  const WaitlistEmptyView({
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
        WaitlistSearchField(controller: searchController, onRefresh: onRefresh),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.schedule,
                    size: 64,
                    color: context.colors.textDisabled,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'В листе ожидания пока ничего нет',
                    style: TextStyle(
                      fontSize: 16,
                      color: context.colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Добавляйте товары, которых нет '
                    'в наличии,\n'
                    'чтобы узнать об их поступлении '
                    'первыми',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.textDisabled,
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
