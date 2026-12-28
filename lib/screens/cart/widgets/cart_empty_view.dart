// lib/screens/cart/widgets/cart_empty_view.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/screens/cart/widgets/cart_city_block.dart';
import 'package:beauty_rosha/screens/catalog/home_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Пустое состояние корзины.
class CartEmptyView extends StatelessWidget {
  /// Создаёт пустое состояние.
  const CartEmptyView({
    required this.statusBarHeight,
    required this.onOpenCityPicker,
    super.key,
  });

  /// Высота статус-бара.
  final double statusBarHeight;

  /// Открыть выбор города.
  final VoidCallback onOpenCityPicker;

  @override
  Widget build(BuildContext context) {
    final city = context.watch<CityProvider>().city;
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(0, statusBarHeight + 12, 0, 0),
          child: CartCityBlock(city: city, onOpenCityPicker: onOpenCityPicker),
        ),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🛒', style: TextStyle(fontSize: 64)),
                const SizedBox(height: 16),
                const Text(
                  'В корзине пока пусто',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'Загляните на главную — собрали там товары,\n'
                  'которые могут вам понравиться',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: context.colors.textMuted,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () =>
                      MainShell.push<void>(context, const HomeScreen()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.colors.brand,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'На главную',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
