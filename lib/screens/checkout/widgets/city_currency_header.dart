// lib/screens/checkout/widgets/city_currency_header.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/widgets/cart/free_delivery_progress_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Заголовок корзины: город + валюта + прогресс бесплатной доставки.
class CityCurrencyHeader extends StatelessWidget {
  /// Создаёт заголовок.
  const CityCurrencyHeader({
    required this.city,
    required this.onCityTap,
    super.key,
    this.cartTotal = 0,
  });

  /// Город.
  final String city;

  /// Сумма корзины (для прогресса доставки).
  final double cartTotal;

  /// Колбэк выбора города.
  final VoidCallback onCityTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: GestureDetector(
        onTap: onCityTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: context.colors.surfaceAlt,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on_outlined,
                color: context.colors.brand,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            city.length > 18
                                ? '${city.substring(0, 15)}...'
                                : city,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: context.colors.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: context.colors.textMuted,
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Builder(
                      builder: (ctx) {
                        final deliveryInfo = ctx
                            .watch<CityProvider>()
                            .deliveryInfo;
                        final providers = deliveryInfo?.providers ?? const [];
                        const logos = {
                          'yandex': 'YandexLogo.png',
                          'ozon': 'OzonLogo.png',
                          'cdek': 'CDEKLogo.png',
                          'fivepost': '5postlogo.png',
                          'russian_post': 'Pochalogo.png',
                          'russianpost': 'Pochalogo.png',
                        };
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (providers.isNotEmpty) ...[
                              Wrap(
                                spacing: 4,
                                children: providers.map((p) {
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: Image.asset(
                                      'assets/images/${logos[p] ?? 'YandexLogo.png'}',
                                      width: 16,
                                      height: 16,
                                      errorBuilder: (_, _, _) =>
                                          const SizedBox(width: 22, height: 22),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 6),
                            ],
                            const FreeDeliveryProgressBar(),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
