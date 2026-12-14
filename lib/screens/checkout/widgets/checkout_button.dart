import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/cart_cleanup.dart';
import 'package:beauty_rosha/core/order_contract.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/screens/checkout/payment_webview_screen.dart';
import 'package:beauty_rosha/screens/checkout/thank_you_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/app_review_service.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/common/gradient_button.dart';
// lib/screens/checkout/widgets/checkout_button.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Кнопка «Оформить заказ» (initiate → create, деньги).
class CheckoutButton extends StatefulWidget {
  /// Создаёт кнопку.
  const CheckoutButton({super.key});

  @override
  State<CheckoutButton> createState() => _CheckoutButtonState();
}

class _CheckoutButtonState extends State<CheckoutButton> {
  static const _logTag = 'CheckoutButton';

  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutProvider>();
    final cart = context.watch<CartProvider>();
    final currency = context.watch<CurrencyProvider>();

    final deliveryCost = checkout.effectiveDeliveryCost;
    final method = checkout.deliveryMethod;
    final paymentMethod = checkout.paymentMethod;
    // Деньги: серверный total (single source of truth, P1).
    // Fallback (сервер не вернул / ошибка) — cart + delivery.
    final finalTotal = checkout.serverTotal ?? (cart.finalTotal + deliveryCost);

    var isReady = false;
    var buttonLabel = '';

    switch (method) {
      case 'pickup-store':
        isReady = checkout.selectedStore != null;
        buttonLabel = isReady
            ? _getButtonLabel(paymentMethod)
            : 'Магазин не выбран';
      case 'courier':
        final hasDateTime =
            (checkout.courierData['delivery_date']?.isNotEmpty ?? false) &&
            (checkout.courierData['delivery_time']?.isNotEmpty ?? false);
        isReady = checkout.courierReady && hasDateTime;
        buttonLabel = isReady
            ? _getButtonLabel(paymentMethod)
            : (!checkout.courierReady
                  ? 'Укажите адрес доставки'
                  : 'Выберите дату и время');
      case 'pickup-point':
        isReady = checkout.selectedPickupPoint != null;
        buttonLabel = isReady
            ? _getButtonLabel(paymentMethod)
            : 'ПВЗ не выбран';
      default:
        buttonLabel = 'Выберите способ доставки';
    }

    return Padding(
      padding: const EdgeInsets.only(left: 24, right: 24, bottom: 16, top: 8),
      child: GradientButton(
        text: buttonLabel,
        trailing: isReady ? _buildPriceWidget(finalTotal, currency) : null,
        onPressed: (isReady && !_isLoading) ? _submitOrder : null,
        isLoading: _isLoading,
        enabled: isReady,
        borderRadius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    );
  }

  String _getButtonLabel(String paymentMethod) {
    switch (paymentMethod) {
      case 'cod':
        return 'Оформить заказ';
      case 'podeli':
        return 'Оплатить';
      default:
        return 'Оплатить';
    }
  }

  /// Виджет цены для правой части кнопки — с правильным fontFamily
  Widget _buildPriceWidget(double total, CurrencyProvider currency) {
    // total приходит в RUB — конвертируем в валюту пользователя (BYN/KZT)
    final converted = currency.convert(total);
    final price = currency.currency == 'BYN'
        ? converted.toStringAsFixed(2)
        : (converted == converted.roundToDouble()
              ? converted.toInt().toString()
              : converted.toStringAsFixed(2));

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: price,
            style: TextStyle(
              fontFamily: currency.fontFamily, // NBRB для BYN
              fontSize: currency.symbolFontSize,
            ),
          ),
          TextSpan(
            text: ' ${currency.symbol}',
            style: TextStyle(
              fontFamily: currency.fontFamily,
              fontSize: currency.symbolFontSize,
            ),
          ),
        ],
      ),
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        color: Colors.white,
        letterSpacing: -0.3,
      ),
    );
  }

  Future<void> _submitOrder() async {
    if (_isLoading) return; // guard: двойной tap = двойной заказ (деньги)
    unawaited(HapticService.heavy());
    final checkout = context.read<CheckoutProvider>();
    final cart = context.read<CartProvider>();
    setState(() => _isLoading = true);

    var deliveryData = <String, dynamic>{};
    switch (checkout.deliveryMethod) {
      case 'pickup-store':
        deliveryData = {
          'store_id': checkout.selectedStore?.id,
          'store_name': checkout.selectedStore?.name,
        };
      case 'courier':
        final courierDate = checkout.courierData['delivery_date'] ?? '';
        final courierTime = checkout.courierData['delivery_time'] ?? '';
        if (courierDate.isEmpty || courierTime.isEmpty) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          showAppleSnackBar(context, 'Выберите дату и время доставки');
          return;
        }
        deliveryData = {
          'address': checkout.courierAddress,
          'delivery_date': courierDate,
          'delivery_time': courierTime,
          'apartment': checkout.courierData['apartment'] ?? '',
          'floor': checkout.courierData['floor'] ?? '',
          'entrance': checkout.courierData['entrance'] ?? '',
          'doorphone': checkout.courierData['doorphone'] ?? '',
          'comments': checkout.courierData['comments'] ?? '',
        };
      case 'pickup-point':
        deliveryData = {
          'point_id': checkout.selectedPickupPoint?.id,
          'provider': checkout.selectedPickupPoint?.provider,
        };
    }

    // Единая точка initiate (ensureDraft). Идемпотентно: если CheckoutScreen
    // уже создал черновик — no-op; иначе создаст с payment_method.
    final checkedIds = cart.checkedIds.toList();
    final draftOk = await checkout.ensureDraft(checkedIds, forceRecalc: true);
    if (!mounted) return;
    if (!draftOk) {
      setState(() => _isLoading = false);
      showAppleSnackBar(
        context,
        'Ошибка создания черновика',
        type: SnackType.error,
      );
      return;
    }
    final actualOrderId = checkout.orderId;
    if (actualOrderId == null) {
      setState(() => _isLoading = false);
      showAppleSnackBar(
        context,
        'Ошибка создания черновика',
        type: SnackType.error,
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('guest_cart_items');
    await prefs.remove('cached_cart_count');

    debugPrint(
      '[ORDER_CREATE] req order_id=$actualOrderId '
      'method=${checkout.deliveryMethod} cost=${checkout.deliveryCost} '
      'pay=${checkout.paymentMethod} bonus=${checkout.bonusAmount} '
      'deliveryData=$deliveryData',
    );

    // create (деньги) — retry:false: повтор при 500 = риск двойного заказа.
    final result = await ApiService.post('/api/orders/create', {
      'order_id': actualOrderId,
      'delivery_method': checkout.deliveryMethod,
      'delivery_cost': checkout.effectiveDeliveryCost,
      'payment_method': checkout.paymentMethod,
      'bonus_amount': checkout.bonusAmount,
      'delivery_data': deliveryData,
    }, retry: false);

    // Шаг 5c-4: лог создания заказа (fire-and-forget, до UI-проверки)
    if (result.isSuccess) {
      final orderId = result.valueOrNull?['order_id'];
      final total = result.valueOrNull?['total'];
      unawaited(() async {
        try {
          await ApiService.post('/api/log/action', {
            'action': 'order_created',
            'entity_type': 'order',
            'entity_id': ?(orderId is int ? orderId : null),
            'payload': {
              'total': ?(total is num ? total : null),
              'payment': checkout.paymentMethod,
              'delivery': checkout.deliveryMethod,
            },
          });
        } on Exception catch (_) {}
      }());
    }

    if (!mounted) return;

    debugPrint(
      '[ORDER_CREATE] resp isFailure=${result.isFailure} '
      'errType=${result.errorOrNull.runtimeType} '
      'errMsg=${result.errorOrNull?.message} '
      'userMsg=${result.errorOrNull?.userMessage} '
      // reason: лог-сообщение, длинная строка
      // ignore: lines_longer_than_80_chars
      'payload=${result.errorOrNull is BusinessError ? (result.errorOrNull! as BusinessError).payload : null} '
      'rawValue=${result.valueOrNull}',
    );

    if (result.isFailure) {
      setState(() => _isLoading = false);

      final error = result.errorOrNull;

      if (error is BusinessError && error.payload['code'] == 'PRICE_CHANGED') {
        showAppleSnackBar(
          context,
          'Цены на товары изменились. Обновляем заказ...',
          type: SnackType.error,
        );

        await Future<void>.delayed(const Duration(milliseconds: 800));

        if (!mounted) return;

        final reinitOk = await checkout.ensureDraft(
          cart.checkedIds.toList(),
          forceRecalc: true,
        );
        if (!mounted) return;
        if (reinitOk) {
          if (checkout.orderId != actualOrderId) {
            checkout.init(checkout.orderId!);
          } else {
            await checkout.reload();
          }
        } else {
          AppLogger.warning(_logTag, 'reinit after PRICE_CHANGED failed');
        }
        return;
      }

      showAppleSnackBar(
        context,
        error?.userMessage ?? 'Ошибка создания заказа',
        type: SnackType.error,
      );
      return;
    }

    final rawMap = result.valueOrNull is Map
        ? result.valueOrNull! as Map
        : const <String, dynamic>{};
    final orderId = extractOrderId(rawMap);
    if (orderId == null) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ошибка создания заказа')));
      return;
    }

    final total = extractTotal(rawMap) ?? 0.0;

    await prefs.remove('cached_orders_data');
    await prefs.remove('cached_orders_timestamp');

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!mounted) return;
    await _openPayment(checkout.paymentMethod, orderId, total);
  }

  Future<bool> _checkBackendOrderPaid({
    required String baseUrl,
    required int orderId,
    required String token,
    required String method,
  }) async {
    try {
      final primaryEndpoint = method == 'yandex_split'
          ? '/api/payment/yandex-pay-check-status'
          : '/api/payment/check-status';
      final headers = <String, String>{'Accept': 'application/json'};
      if (token.isNotEmpty) {
        headers['Cookie'] = 'remember_token=$token';
      }

      for (final ep in [primaryEndpoint, '/api/orders/status']) {
        final uri = Uri.parse('$baseUrl$ep').replace(
          queryParameters: {'order_id': orderId.toString(), 'token': token},
        );
        final resp = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 4));
        if (resp.statusCode == 200) {
          final raw = json.decode(resp.body);
          if (raw is Map) {
            final nested = raw['data'] is Map
                ? raw['data'] as Map
                : const <String, dynamic>{};
            final pStatus =
                (raw['status'] ??
                        raw['payment_status'] ??
                        nested['status'] ??
                        nested['payment_status'] ??
                        '')
                    .toString();
            final oStatus =
                (raw['order_status'] ?? nested['order_status'] ?? '')
                    .toString();
            if (pStatus == 'paid' ||
                pStatus == 'completed' ||
                pStatus == 'captured' ||
                oStatus == 'processing' ||
                oStatus == 'completed') {
              return true;
            }
          }
        }
      }
    } on Exception catch (_) {}
    return false;
  }

  Future<void> _completeOrderNavigation({
    required int orderId,
    required bool isPaid,
  }) async {
    if (!mounted) return;
    final cart = context.read<CartProvider>();
    context.read<OrderRefreshProvider>().notifyOrderChanged();

    if (isPaid) {
      // Bug-2: чистим ВСЮ корзину
      // (вынесено в clearCartAfterPayment, тестируемо)
      await clearCartAfterPayment(cart);
      if (!mounted) return; // async gap guard
      Navigator.of(context).popUntil((route) => route.isFirst);
      unawaited(AppReviewService.recordOrderPlaced());
      unawaited(
        MainShell.push<void>(context, ThankYouScreen(orderId: orderId)),
      );
    } else {
      // WebView уже закрыт (сделал pop(false) сам в PaymentWebViewScreen).
      // Здесь мы уже на CheckoutScreen — второй pop() выбрасывал в корзину.
      // Только показываем SnackBar, ничего не закрываем.
      debugPrint('🧾 [NAV] unpaid order=$orderId — остаёмся на CheckoutScreen');
      showAppleSnackBar(
        context,
        'Оплата заказа №$orderId не завершена. Вы можете повторить оплату.',
        type: SnackType.error,
      );
    }
  }

  Future<void> _openPayment(String method, int orderId, double total) async {
    if (method == 'cod' || method == 'invoice') {
      unawaited(_completeOrderNavigation(orderId: orderId, isPaid: true));
      return;
    }

    const baseUrl = ApiConfig.baseUrl;
    final prefs = await SharedPreferences.getInstance();
    var token = prefs.getString('remember_token') ?? '';

    if (token.isEmpty) {
      final cookies = ApiService.cookies ?? '';
      for (final cookie in cookies.split('; ')) {
        if (cookie.startsWith('remember_token=')) {
          token = cookie.replaceFirst('remember_token=', '');
          await prefs.setString('remember_token', token);
          break;
        }
      }
    }

    final refreshResult = await ApiService.post('/api/auth/refresh-token', {});

    if (!mounted) return;

    if (refreshResult.isSuccess) {
      final refreshData = refreshResult.valueOrNull;
      final nested = refreshData?['data'];
      final nestedMap = nested is Map<String, dynamic> ? nested : null;
      final newToken =
          refreshData?['remember_token'] as String? ??
          refreshData?['token'] as String? ??
          nestedMap?['remember_token'] as String? ??
          nestedMap?['token'] as String? ??
          '';
      if (newToken.isNotEmpty) {
        token = newToken;
        await prefs.setString('remember_token', token);
      }
    } else {
      AppLogger.warning(
        _logTag,
        'refresh-token failed: ${refreshResult.errorOrNull?.message}',
      );
    }

    if (token.isEmpty) {
      if (!mounted) return;
      showAppleSnackBar(
        context,
        'Ошибка авторизации. Перезайдите в приложение.',
        type: SnackType.error,
      );
      return;
    }

    final String paymentUrl;
    if (method == 'podeli') {
      paymentUrl =
          '$baseUrl/api/payment/podeli-pay'
          '?order_id=$orderId'
          '&amount=${total.toInt()}'
          '&token=$token';
    } else if (method == 'yandex_split') {
      paymentUrl =
          '$baseUrl/api/payment/yandex-pay'
          '?order_id=$orderId'
          '&amount=${total.toInt()}'
          '&token=$token';
    } else if (method == 'sber') {
      paymentUrl =
          '$baseUrl/api/payment/sber-pay'
          '?order_id=$orderId'
          '&amount=${total.toInt()}'
          '&token=$token';
    } else {
      paymentUrl =
          '$baseUrl/api/payment/pay'
          '?order_id=$orderId'
          '&amount=${total.toInt()}'
          '&token=$token';
    }

    if (!mounted) return;

    final paymentResult = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PaymentWebViewScreen(
          paymentUrl: paymentUrl,
          orderId: orderId,
          authToken: token,
        ),
      ),
    );

    if (!mounted) return;

    final isPaid =
        paymentResult ??
        false ||
            await _checkBackendOrderPaid(
              baseUrl: baseUrl,
              orderId: orderId,
              token: token,
              method: method,
            );

    if (!mounted) return;

    unawaited(_completeOrderNavigation(orderId: orderId, isPaid: isPaid));
  }
}
