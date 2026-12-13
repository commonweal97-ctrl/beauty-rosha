// lib/screens/checkout/checkout_screen.dart
import 'dart:async';
import 'dart:math';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/price_formatter.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/checkout/widgets/bonus_block.dart';
import 'package:beauty_rosha/screens/checkout/widgets/checkout_button.dart';
import 'package:beauty_rosha/screens/checkout/widgets/city_currency_header.dart';
import 'package:beauty_rosha/screens/checkout/widgets/delivery_method_selector.dart';
import 'package:beauty_rosha/screens/checkout/widgets/order_items_block.dart';
import 'package:beauty_rosha/screens/checkout/widgets/order_summary_block.dart';
import 'package:beauty_rosha/screens/checkout/widgets/payment_methods_block.dart';
import 'package:beauty_rosha/services/analytics_service.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/widgets/city_picker.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

/// Экран оформления заказа (единая точка `ensureDraft`, §2.1).
class CheckoutScreen extends StatefulWidget {
  /// Создаёт экран (`orderId` — deep-link, `productIds` — ensureDraft).
  const CheckoutScreen({super.key, this.orderId, this.productIds});

  /// Deep-link (push): готовый черновик.
  final int? orderId;

  /// Из корзины / «Купить сейчас» / cross-sell: ensureDraft создаст черновик.
  final List<int>? productIds;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _preloadStarted = false;

  static const _logTag = 'CheckoutScreen';

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreen('checkout_${widget.orderId ?? 'new'}');

    // precacheImage требует MediaQuery (InheritedWidget) — нельзя в initState.
    // Правило 67: откладываем на post-frame, чтобы контекст был готов.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _preloadStarted) return;
      _preloadStarted = true;
      _preloadMapTiles();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final checkout = context.read<CheckoutProvider>();
      final cart = context.read<CartProvider>();

      if (widget.orderId != null) {
        checkout.init(widget.orderId!);
      } else if (widget.productIds != null) {
        final ok = await checkout.ensureDraft(widget.productIds!);
        if (!ok || !mounted) return;
      }

      if (cart.finalTotal > 0) {
        checkout.updateCartTotal(cart.finalTotal);
      }

      final city = context.read<CityProvider>().city;
      _updateDeliveryMethodForCity(checkout, city);
    });
  }

  Future<void> _preloadMapTiles() async {
    var center = const LatLng(53.23, 34.32);

    final city = context.read<CityProvider>().city;

    final cityCoords = {
      'брянск': (53.23, 34.32),
      'москва': (55.75, 37.61),
      'санкт-петербург': (59.93, 30.31),
      'екатеринбург': (56.83, 60.60),
    };

    final lowerCity = city.toLowerCase();
    for (final entry in cityCoords.entries) {
      if (lowerCity.contains(entry.key)) {
        center = LatLng(entry.value.$1, entry.value.$2);
        break;
      }
    }

    for (final zoom in [12, 13]) {
      final n = pow(2, zoom).toDouble();
      final tileX = ((center.longitude + 180) / 360 * n).floor();
      final latRad = center.latitude * pi / 180;
      final tileY = ((1 - log(tan(latRad) + 1 / cos(latRad)) / pi) / 2 * n)
          .floor();

      for (var dx = -2; dx <= 2; dx++) {
        for (var dy = -2; dy <= 2; dy++) {
          final url =
              'https://tile.openstreetmap.org/$zoom/${tileX + dx}/${tileY + dy}.png';
          try {
            if (!mounted) return;
            await precacheImage(NetworkImage(url), context);
          } on Exception catch (_) {
            // Тайл не загрузился — не критично.
          }
        }
      }
    }
  }

  void _updateDeliveryMethodForCity(CheckoutProvider checkout, String city) {
    final methods = _getLocalMethods(city);
    if (methods.isEmpty) return;

    if (!methods.contains(checkout.deliveryMethod)) {
      HapticService.light();
      checkout.setDeliveryMethod(methods.first);
    }
  }

  Future<void> _onCitySelected(String city, String country) async {
    final checkout = context.read<CheckoutProvider>();

    final deselectResult = await ApiService.post('/api/pickup/deselect', {
      'keep_method': true,
    });

    if (deselectResult.isFailure) {
      AppLogger.warning(
        _logTag,
        'deselect pickup failed: '
        '${deselectResult.errorOrNull?.message}',
      );
    }

    if (!mounted) return;

    final result = await ApiService.get(
      '/api/delivery/check-city?city=$city&country=$country',
    );

    if (!mounted) return;

    if (result.isSuccess) {
      final data = result.valueOrNull?['data'];
      final methodsRaw = data is Map ? data['methods'] : null;
      if (methodsRaw is List) {
        final methods = methodsRaw.whereType<String>().toList(growable: false);
        if (methods.isNotEmpty) {
          unawaited(HapticService.light());
          checkout.setDeliveryMethod(methods.first);
        }
      }
    } else {
      AppLogger.warning(
        _logTag,
        'check-city("$city") failed: ${result.errorOrNull?.message}',
      );
      final localMethods = _getLocalMethods(city);
      if (localMethods.isNotEmpty) {
        unawaited(HapticService.light());
        checkout.setDeliveryMethod(localMethods.first);
      }
    }

    if (!mounted) return;

    await context.read<CityProvider>().setCity(city, country);
  }

  List<String> _getLocalMethods(String city) {
    final lower = city.toLowerCase();
    if (['брянск', 'путевка', 'супонево'].any(lower.contains)) {
      return ['pickup-store', 'courier'];
    }
    const oblast = [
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
    if (oblast.any(lower.contains)) {
      return ['pickup-store', 'pickup-point'];
    }
    return ['pickup-point'];
  }

  void _openCityPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) => CityPicker(onSelect: _onCitySelected),
    );
  }

  String _pluralItems(int n) {
    final m10 = n % 10;
    final m100 = n % 100;
    if (m10 == 1 && m100 != 11) return 'товар';
    if (m10 >= 2 && m10 <= 4 && (m100 < 10 || m100 >= 20)) {
      return 'товара';
    }
    return 'товаров';
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final checkout = context.watch<CheckoutProvider>();
    final currency = context.watch<CurrencyProvider>();
    final city = context.watch<CityProvider>().city;

    final checkedCount = cart.checkedIds.fold(
      0,
      (sum, id) => sum + (cart.items[id] ?? 0),
    );
    final checkedTotal = cart.finalTotal;
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    if (cart.loaded && cart.finalTotal > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        checkout.updateCartTotal(cart.finalTotal);
        AnalyticsService.logCheckout(checkedTotal, checkedCount);
      });
    }

    return Scaffold(
      backgroundColor: context.colors.surfaceAlt,
      body: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: topPadding + 48),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 180),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        CityCurrencyHeader(
                          city: city,
                          onCityTap: _openCityPicker,
                        ),
                        DeliveryMethodSelector(city: city),
                        const BonusBlock(),
                        const PaymentMethodsBlock(),
                        const OrderItemsBlock(),
                        const OrderSummaryBlock(),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              child: Container(
                padding: EdgeInsets.only(top: topPadding, bottom: 4),
                color: context.colors.surface,
                child: Row(
                  children: [
                    const SizedBox(width: 8),
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: context.colors.error,
                        size: 22,
                      ),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Оформление заказа',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$checkedCount ${_pluralItems(checkedCount)}, ',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.colors.textPrimary,
                                  fontFamily: currency.fontFamily,
                                ),
                              ),
                              context.formatPrice(
                                checkedTotal,
                                color: context.colors.textMuted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: bottomPadding > 0 ? bottomPadding + 0 : 16,
            left: 0,
            right: 0,
            child: const CheckoutButton(),
          ),
        ],
      ),
    );
  }
}
