// lib/screens/checkout/widgets/delivery_method_selector.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:beauty_rosha/models/pickup_provider_meta.dart';
import 'package:beauty_rosha/models/store.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/screens/checkout/pickup_map_screen.dart';
import 'package:beauty_rosha/screens/checkout/store_map_screen.dart';
import 'package:beauty_rosha/screens/checkout/widgets/courier_delivery_form.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

part 'delivery_method_selector/delivery_method_buttons.dart';
part 'delivery_method_selector/delivery_method_options.dart';

/// Выбор способа доставки (курьер/ПВЗ/почта).
class DeliveryMethodSelector extends StatelessWidget {
  /// Создаёт выбор.
  const DeliveryMethodSelector({super.key, this.city = ApiConfig.defaultCity});

  /// Город.
  final String city;

  bool _isBryanskCity(String city) {
    final lower = city.toLowerCase();
    return [
      'брянск',
      'путевка',
      'супонево',
    ].any((c) => lower == c || lower.contains(c));
  }

  bool _isBryanskOblast(String city) {
    final lower = city.toLowerCase();
    if (_isBryanskCity(city)) return false;

    final oblastCities = [
      'почеп',
      'погар',
      'унеча',
      'дятьково',
      'сельцо',
      'фокино',
      'клинцы',
      'новозыбков',
      'стародуб',
      'трубчевск',
      'карачев',
      'жуковка',
      'сураж',
      'мглин',
      'суземка',
      'комаричи',
      'навля',
      'выгоничи',
    ];
    return oblastCities.any(lower.contains);
  }

  /// SSOT: способы доставки — с сервера (`estimate.delivery_methods`).
  /// Fallback на локальную логику — только если сервер поле не отдал
  /// (старый бэкенд / ещё не загружено).
  List<String> _resolveMethods(BuildContext context, String city) {
    final server = context.read<CityProvider>().deliveryMethods;
    if (server.isNotEmpty) return server;
    return _getAvailableMethods(city);
  }

  /// FALLBACK (не SSOT): старая клиентская логика по имени города.
  /// Используется только если сервер не вернул delivery_methods.
  List<String> _getAvailableMethods(String city) {
    if (_isBryanskCity(city)) return ['pickup-store', 'courier'];
    if (_isBryanskOblast(city)) return ['pickup-store', 'pickup-point'];
    return ['pickup-point'];
  }

  String _formatDays(int days) {
    if (days % 10 == 1 && days % 100 != 11) return '$days день';
    if (days % 10 >= 2 &&
        days % 10 <= 4 &&
        (days % 100 < 10 || days % 100 >= 20)) {
      return '$days дня';
    }
    return '$days дней';
  }

  String _formatDeliveryDays(String daysStr) {
    final parts = daysStr.replaceAll(RegExp(r'[^0-9\-]'), '').split('-');
    if (parts.length == 2) {
      final min = int.tryParse(parts[0]) ?? 0;
      final max = int.tryParse(parts[1]) ?? 0;
      if (min == max) return _formatDays(min);
      return '${_formatDays(min)} – ${_formatDays(max)}';
    }
    final single = int.tryParse(parts[0]) ?? 0;
    return _formatDays(single);
  }

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutProvider>();
    final methods = _resolveMethods(context, city);
    final hasCourier = methods.contains('courier');
    final hasPickupPoint = methods.contains('pickup-point');
    final showSwitcher = hasCourier;

    return Container(
      color: context.colors.surface,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Способ доставки',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          if (showSwitcher) _buildSwitcher(context, checkout),
          SizedBox(height: showSwitcher ? 16 : 0),

          // 🔥 Показываем pickup-опции только если метод НЕ courier
          if (checkout.deliveryMethod != 'courier' &&
              (methods.contains('pickup-store') ||
                  methods.contains('pickup-point')))
            _buildPickupOptions(checkout, context, hasPickupPoint),

          if (checkout.deliveryMethod == 'courier' && hasCourier)
            const CourierDeliveryForm(),
        ],
      ),
    );
  }
}
