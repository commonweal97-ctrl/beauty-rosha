// lib/models/order_detail_view.dart
//
// Pure-вычисления экрана деталей заказа (деньги/статусы/доставка).
// Вынесено из order_detail_screen (бог-метод build) — тестируется без виджета.

import 'dart:convert';

import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/json_utils.dart' as ju;

/// Вычисленные поля заказа для отображения (без виджета/state).
class OrderDetailView {
  /// Создаёт view.
  const OrderDetailView({
    required this.saleDiscount,
    required this.loyaltyDiscount,
    required this.promoDiscount,
    required this.firstOrderDiscount,
    required this.bonusDiscount,
    required this.deliveryCost,
    required this.total,
    required this.subtotal,
    required this.deliveryMethod,
    required this.paymentMethod,
    required this.isPaid,
    required this.orderStatus,
    required this.canPay,
    required this.canCancel,
    required this.deliveryData,
    required this.provider,
    required this.isExportedToDelivery,
    required this.showTracking,
  });

  /// Строит view из сырого заказа (`GET /api/orders/{id}`).
  factory OrderDetailView.fromOrder(Map<String, dynamic> order) {
    final saleDiscount = ju.asDouble(order['sale_discount'] ?? 0) ?? 0;
    final loyaltyDiscount = ju.asDouble(order['loyalty_discount']) ?? 0;
    final promoDiscount = ju.asDouble(order['promo_discount']) ?? 0;
    final firstOrderDiscount =
        ju.asDouble(order['first_order_discount'] ?? 0) ?? 0;
    final bonusDiscount = ju.asDouble(order['bonus_discount']) ?? 0;
    final deliveryCost = ju.asDouble(order['delivery_cost']) ?? 0;
    final total = ju.asDouble(order['total']) ?? 0;
    // Сервер — источник (orders.subtotal в GET /api/orders/detail).
    // Fallback — формула для старых ответов без поля.
    final subtotal =
        ju.asDouble(order['subtotal']) ??
        (total +
            saleDiscount +
            loyaltyDiscount +
            promoDiscount +
            firstOrderDiscount +
            bonusDiscount -
            deliveryCost);

    final deliveryMethod = asString(order['delivery_method']) ?? '';
    final paymentMethod = asString(order['payment_method']) ?? '';
    final isPaid = asString(order['payment_status']) == 'paid';
    final orderStatus = asString(order['status']) ?? '';

    const terminalStatuses = {
      'completed',
      'cancelled',
      'returned',
      'partial_returned',
    };
    final canPay = !isPaid && !terminalStatuses.contains(orderStatus);
    final canCancel = !terminalStatuses.contains(orderStatus);

    final deliveryData = parseDeliveryData(order['delivery_data']);
    final provider = (deliveryData['provider'] ?? '').toString();

    final isExportedToDelivery =
        order['cdek_export_status'] == 'success' ||
        order['yandex_export_status'] == 'success' ||
        order['fivepost_export_status'] == 'success' ||
        order['russianpost_export_status'] == 'success' ||
        order['ozon_export_status'] == 'success';

    final showTracking =
        deliveryMethod == 'pickup-point' &&
        const {
          'cdek',
          'yandex',
          'fivepost',
          'russian_post',
          'ozon',
        }.contains(provider) &&
        isExportedToDelivery;

    return OrderDetailView(
      saleDiscount: saleDiscount,
      loyaltyDiscount: loyaltyDiscount,
      promoDiscount: promoDiscount,
      firstOrderDiscount: firstOrderDiscount,
      bonusDiscount: bonusDiscount,
      deliveryCost: deliveryCost,
      total: total,
      subtotal: subtotal,
      deliveryMethod: deliveryMethod,
      paymentMethod: paymentMethod,
      isPaid: isPaid,
      orderStatus: orderStatus,
      canPay: canPay,
      canCancel: canCancel,
      deliveryData: deliveryData,
      provider: provider,
      isExportedToDelivery: isExportedToDelivery,
      showTracking: showTracking,
    );
  }

  /// Парсит `delivery_data` (строка JSON или Map). Всегда возвращает Map.
  static Map<String, dynamic> parseDeliveryData(Object? raw) {
    Object? parsed;
    if (raw != null) {
      if (raw is String) {
        try {
          parsed = jsonDecode(raw);
        } on FormatException catch (_) {
          parsed = null;
        }
      } else {
        parsed = raw;
      }
    }
    if (parsed is Map) return Map<String, dynamic>.from(parsed);
    return <String, dynamic>{};
  }

  /// Скидка по акции (sale).
  final double saleDiscount;

  /// Скидка по лояльности.
  final double loyaltyDiscount;

  /// Скидка по промокоду.
  final double promoDiscount;

  /// Скидка первого заказа.
  final double firstOrderDiscount;

  /// Скидка бонусами.
  final double bonusDiscount;

  /// Стоимость доставки.
  final double deliveryCost;

  /// Итоговая сумма.
  final double total;

  /// Сумма товаров (total + скидки − доставка).
  final double subtotal;

  /// Способ доставки (pickup-store/courier/pickup-point).
  final String deliveryMethod;

  /// Способ оплаты.
  final String paymentMethod;

  /// Оплачен ли заказ.
  final bool isPaid;

  /// Статус заказа.
  final String orderStatus;

  /// Можно ли оплатить.
  final bool canPay;

  /// Можно ли отменить.
  final bool canCancel;

  /// delivery_data (Map).
  final Map<String, dynamic> deliveryData;

  /// Провайдер доставки (cdek/yandex/...).
  final String provider;

  /// Экспортирован ли заказ в службу доставки.
  final bool isExportedToDelivery;

  /// Показывать ли трекинг.
  final bool showTracking;
}
