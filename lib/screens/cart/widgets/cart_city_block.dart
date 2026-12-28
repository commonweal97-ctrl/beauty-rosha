// lib/screens/cart/widgets/cart_city_block.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/widgets/cart/free_delivery_progress_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const Map<String, String> _providerLogos = {
  'yandex': 'YandexLogo.png',
  'ozon': 'OzonLogo.png',
  'cdek': 'CDEKLogo.png',
  'fivepost': '5postlogo.png',
  'russian_post': 'Pochalogo.png',
};

/// Город и условия доставки в шапке корзины.
class CartCityBlock extends StatelessWidget {
  /// Создаёт блок города.
  const CartCityBlock({
    required this.city,
    required this.onOpenCityPicker,
    super.key,
  });

  /// Название города.
  final String city;

  /// Открыть выбор города.
  final VoidCallback onOpenCityPicker;

  @override
  Widget build(BuildContext context) {
    final deliveryInfo = context.watch<CityProvider>().deliveryInfo;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: GestureDetector(
        onTap: onOpenCityPicker,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Иконка города в акцентном кружке
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.colors.brand.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  color: context.colors.brand,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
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
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right,
                          color: context.colors.textMuted,
                          size: 22,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (deliveryInfo != null) ...[
                      Text(
                        deliveryInfo.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: context.colors.brand,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            deliveryInfo.subtitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.textMuted,
                            ),
                          ),
                          if (deliveryInfo.providers.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            ...deliveryInfo.providers.map(
                              (p) => Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: Image.asset(
                                    'assets/images/'
                                    '${_providerLogos[p] ?? 'YandexLogo.png'}',
                                    width: 16,
                                    height: 16,
                                    errorBuilder: (_, _, _) =>
                                        const SizedBox(width: 16, height: 16),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    const FreeDeliveryProgressBar(),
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
